import 'package:acs_ui/l10n.dart';
import 'package:acs_ui/names.dart';
import 'package:material_ui/material_ui.dart';
import 'package:logging/logging.dart';

final Logger _logger = Logger('ActionResult');
// Shows the result of an action on a door or on the doors of an area, as in the prototype:
//  - serious errors (or an area where some doors couldn't do it): a dialog that must be closed
//  - minor errors (the door was already as wanted) and success: a brief dark SnackBar

// An action that couldn't be done on one door, built from the answer of the server
class _DoorError {
  final String doorId;
  final String action;
  final String message; // translated
  final String? serverMessage; // as sent by the server, to choose the icon of the dialog
  final bool serious;

  const _DoorError(this.doorId, this.action, this.message, this.serverMessage, this.serious);
}

// Reads the answer of one door (the answer of /reader, or each element of requestsDoors in
// the answer of /area). Returns null if the action was done.
//  - done == false and actionError != null: the door couldn't do it in its current state,
//    actionErrorLevel says if it's "serious" or "minor" (the door was already as wanted)
//  - done == false and actionError == null: not authorized, always serious
// The texts are translated: the action, and the messages of the server (see tr())
_DoorError? _doorError(BuildContext context, Map<String, dynamic> answer) {
  // only when the server explicitly says it wasn't done
  if (answer['done'] != false) {
    return null;
  }
  // the name shown for the door (custom name if it has one), not only its id
  final String doorId = placeName(context, nameDoor, answer['doorId'] ?? '?');
  final String action = tr(context, 'action.${answer['action'] ?? ''}');
  final dynamic actionError = answer['actionError'];
  if (actionError != null) {
    final bool serious = answer['actionErrorLevel'] != 'minor';
    return _DoorError(doorId, action, tr(context, actionError), actionError, serious);
  }
  final List<dynamic> reasons = answer['reasons'] ?? <dynamic>[];
  final String notAuthorized = tr(context, 'not_authorized');
  final String message = reasons.isEmpty
      ? notAuthorized
      : '$notAuthorized, ${reasons.map((r) => tr(context, r.toString())).join(', ')}';
  return _DoorError(doorId, action, message, null, true);
}

// One line per different (action, message), joining the doors that share it,
// e.g. "D3, D5, D6 (lock): Door is already locked"
List<String> _groupedLines(List<_DoorError> errors) {
  final Map<(String, String), List<String>> groups = {}; // keeps insertion order
  for (final _DoorError e in errors) {
    groups.putIfAbsent((e.action, e.message), () => <String>[]).add(e.doorId);
  }
  return groups.entries
      .map((g) => "${g.value.join(', ')} (${g.key.$1}): ${g.key.$2}")
      .toList();
}

String _capitalize(String text) =>
    text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

// Shows the result of an action on one door or on all the doors of an area.
// subject: what the action was done on (name of the door or of the area)
//  - some serious error: dialog. Its title says if nothing was done ("Could not lock D3") or
//    only some doors ("Lock incomplete"), the minor errors are added below, smaller
//  - only minor errors: dark SnackBar with them, 3 s
//  - everything done: dark SnackBar, 2 s ("Hall (Lock): done")
void showActionResult(BuildContext context, List<dynamic> doorAnswers,
    {required String subject}) {
  if (doorAnswers.isEmpty) {
    return; // nothing was done (e.g. an area without doors)
  }
  final List<_DoorError> serious = <_DoorError>[];
  final List<_DoorError> minor = <_DoorError>[];
  for (final dynamic answer in doorAnswers) {
    final _DoorError? error = _doorError(context, answer as Map<String, dynamic>);
    if (error != null) {
      (error.serious ? serious : minor).add(error);
    }
  }
  for (final _DoorError e in serious) {
    _logger.warning("${e.doorId} (${e.action}): ${e.message}");
  }
  for (final _DoorError e in minor) {
    _logger.info("${e.doorId} (${e.action}): ${e.message}");
  }
  // the action is the same for all the doors
  final String actionKey = '${doorAnswers.first['action']}';
  final String action = tr(context, 'action.$actionKey');
  if (serious.isNotEmpty) {
    final int done = doorAnswers.length - serious.length - minor.length;
    _showErrorDialog(context,
        actionKey: actionKey,
        action: action,
        subject: subject,
        singleDoor: doorAnswers.length == 1,
        someDone: done > 0,
        serious: serious,
        minor: minor);
    return;
  }
  if (minor.isNotEmpty) {
    // one door: only its message ("The door is already locked")
    _showSnackBar(
        context,
        doorAnswers.length == 1 ? _capitalize(minor.first.message) : _groupedLines(minor).join('\n'),
        const Duration(seconds: 3));
    return;
  }
  _logger.info("$subject ($action): done");
  _showSnackBar(context, "$subject ($action): ${tr(context, 'result.done')}",
      const Duration(seconds: 2));
}

// Brief informative notice, like the minor errors (e.g. "Stairs has no doors")
void showInfoMessage(BuildContext context, String text) =>
    _showSnackBar(context, text, const Duration(seconds: 3));

// dark SnackBar of the theme (inverse surface), floating, only the text, as in the prototype
void _showSnackBar(BuildContext context, String text, Duration duration) {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar(); // don't pile up notices of previous actions
  messenger.showSnackBar(SnackBar(content: Text(text), duration: duration));
}

// Dialog of the prototype for the errors: icon, title, explanation and "OK"
//  - icon: a lock if a door was locked, a warning in any other case
//  - title: "Could not open D3", or "Lock incomplete" if some doors of an area did it
//  - text: for one door only its message, for an area the doors and why, grouped
void _showErrorDialog(BuildContext context,
    {required String actionKey,
    required String action,
    required String subject,
    required bool singleDoor,
    required bool someDone,
    required List<_DoorError> serious,
    required List<_DoorError> minor}) {
  final bool lockedDoor = serious.any((_DoorError e) => e.serverMessage == 'Door is locked');
  final String title = someDone
      ? trOr(context, 'result.incomplete.$actionKey', tr(context, 'result.incomplete'))
      : trf(context, 'result.failed', {'action': action.toLowerCase(), 'subject': subject});
  showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      final ColorScheme colors = Theme.of(context).colorScheme;
      final TextTheme text = Theme.of(context).textTheme;
      final TextStyle? body = text.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
      return AlertDialog(
        icon: Icon(lockedDoor ? Icons.lock : Icons.warning_amber),
        title: Text(title),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (someDone)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(tr(context, 'result.incomplete_body'), style: body),
                  ),
                // one door: only its message. An area: a card for each door that failed, so
                // it's clear which doors they are, and then the minor ones, in grey
                if (singleDoor)
                  Text(_capitalize(serious.first.message), style: body)
                else ...<Widget>[
                  for (final _DoorError e in serious) _DoorErrorCard(e),
                  for (final _DoorError e in minor) _DoorErrorCard(e),
                ],
              ],
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(tr(context, 'ok')),
          ),
        ],
      );
    },
  );
}

// A door that couldn't do the action, in the dialog of an area: icon of a door in a circle (red
// if it's serious, grey if it's minor), the name of the door in bold and below the action and
// the reason, inside a card with a border, like the cards of the doors in ScreenSpace
class _DoorErrorCard extends StatelessWidget {
  final _DoorError error;

  const _DoorErrorCard(this.error);

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border.all(color: error.serious ? colors.error : colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 18,
            backgroundColor: error.serious ? colors.errorContainer : colors.secondaryContainer,
            foregroundColor:
                error.serious ? colors.onErrorContainer : colors.onSecondaryContainer,
            child: const Icon(Icons.door_front_door, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('${tr(context, 'kind.door')} ${error.doorId}',
                    style: text.titleSmall?.copyWith(color: colors.onSurface)),
                Text('${error.action} · ${_capitalize(error.message)}',
                    style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
