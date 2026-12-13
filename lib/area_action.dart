import 'package:acs_ui/action_errors.dart';
import 'package:acs_ui/area_widgets.dart';
import 'package:acs_ui/l10n.dart';
import 'package:acs_ui/names.dart';
import 'package:acs_ui/requests.dart';
import 'package:acs_ui/state_labels.dart';
import 'package:acs_ui/tree.dart';
import 'package:material_ui/material_ui.dart';
import 'package:logging/logging.dart';

final Logger _logger = Logger('AreaAction');

// Locks or unlocks the doors of an area. Used by the buttons of the card of the area in
// ScreenPartition and ScreenSpace, that's why it's here and not repeated in both screens:
//  1. if the area has no doors, only says so (there is nothing to lock)
//  2. asks the server for the doors of the area and asks for confirmation with the dialog of
//     the prototype: "Lock «Ground floor»? 4 doors will be locked.", and below a collapsed
//     "Choose doors" to leave some of them out
//  3. sends the request, only with the checked doors, and shows the result
//     (errors, or a brief notice if everything was done)
//  4. calls onDone, to refresh the screen
Future<void> runAreaAction(BuildContext context,
    {required String action,
    required String areaId,
    required int doorsTotal,
    required VoidCallback onDone}) async {
  final String areaName = placeName(context, nameArea, areaId);
  if (doorsTotal == 0) {
    showInfoMessage(context, trf(context, 'area.no_doors_action', {'area': areaName}));
    return;
  }
  final List<AreaDoor> doors;
  try {
    doors = await getAreaDoors(areaId);
  } catch (e) {
    _logger.warning("Could not get the doors of $areaId: $e");
    if (context.mounted) {
      showInfoMessage(context, trf(context, 'error.doors', {'area': areaName}));
    }
    return;
  }
  if (!context.mounted) {
    return; // the screen was closed while waiting
  }
  final List<String>? selected = await showDialog<List<String>>(
    context: context,
    builder: (BuildContext context) =>
        _AreaActionDialog(action: action, areaName: areaName, doors: doors),
  );
  // cancelled (or closed tapping outside), or the screen was closed meanwhile
  if (selected == null || selected.isEmpty || !context.mounted) {
    return;
  }
  // all the doors checked: a normal area request. If not, only the checked ones
  final List<String>? doorIds = selected.length == doors.length ? null : selected;
  _logger.info("$action area $areaId, doors ${doorIds ?? 'all'}");
  final Map<String, dynamic> answer =
      await sendActionArea(action, areaId, doorIds: doorIds);
  if (!context.mounted) {
    return;
  }
  showActionResult(context, (answer['requestsDoors'] as List<dynamic>?) ?? <dynamic>[],
      subject: areaName);
  onDone();
}

// Confirmation dialog of the prototype: icon, "Lock «Ground floor»?", how many doors will be
// affected and a hint. The count includes all the checked doors, also the ones that won't
// be able to do it (e.g. an open door can't be locked): the result says it afterwards.
// Below, "Choose doors (4/4)", collapsed: unfolded, each door has a checkbox, all checked at
// the beginning. Returns the ids of the checked doors, or null if cancelled
class _AreaActionDialog extends StatefulWidget {
  final String action; // "lock" or "unlock"
  final String areaName;
  final List<AreaDoor> doors;

  const _AreaActionDialog(
      {required this.action, required this.areaName, required this.doors});

  @override
  State<_AreaActionDialog> createState() => _AreaActionDialogState();
}

class _AreaActionDialogState extends State<_AreaActionDialog> {
  late final Set<String> _selected; // ids of the checked doors

  @override
  void initState() {
    super.initState();
    _selected = <String>{for (final AreaDoor door in widget.doors) door.id};
  }

  // checkbox "All the doors": checked, unchecked, or a dash (null) if only some are checked
  bool? get _allValue {
    if (_selected.length == widget.doors.length) {
      return true;
    }
    return _selected.isEmpty ? false : null;
  }

  void _toggleAll() {
    setState(() {
      if (_selected.length == widget.doors.length) {
        _selected.clear();
      } else {
        _selected.addAll(widget.doors.map((AreaDoor door) => door.id));
      }
    });
  }

  void _toggle(AreaDoor door, bool? checked) {
    setState(() {
      if (checked == true) {
        _selected.add(door.id);
      } else {
        _selected.remove(door.id);
      }
    });
  }

  // "4 doors will be locked." / "1 door will be locked.", shown as tooltip of the pill
  String _countText(BuildContext context) {
    final int n = _selected.length;
    final String key = n == 1 ? 'confirm.${widget.action}.one' : 'confirm.${widget.action}.many';
    return trf(context, key, {'n': '$n'});
  }

  // How many doors the action affects, highlighted instead of a sentence:
  //   [ 🚪 4  →  🔒 ]   (lock, light red)      [ 🚪 4  →  🔓 ]   (unlock, grey)
  // with the colors of the labels "Locked" and "Closed". It changes when doors are unchecked
  Widget _countPill(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool lock = widget.action == "lock";
    final Color background = lock ? colors.errorContainer : colors.secondaryContainer;
    final Color foreground = lock ? colors.onErrorContainer : colors.onSecondaryContainer;
    return Tooltip(
      message: _countText(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.door_front_door, color: foreground),
            const SizedBox(width: 6),
            Text('${_selected.length}',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(color: foreground, fontWeight: FontWeight.bold)),
            const SizedBox(width: 10),
            Icon(Icons.arrow_forward, size: 18, color: foreground),
            const SizedBox(width: 10),
            Icon(lock ? Icons.lock : Icons.lock_open, color: foreground),
          ],
        ),
      ),
    );
  }

  // border of the box of "Choose doors", folded or unfolded
  ShapeBorder _boxShape(ColorScheme colors) => RoundedRectangleBorder(
        side: BorderSide(color: colors.outline),
        borderRadius: BorderRadius.circular(12),
      );

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final TextStyle? body = text.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    return AlertDialog(
      icon: Icon(widget.action == "lock" ? Icons.lock : Icons.lock_open),
      title: Text(trf(context, 'confirm.${widget.action}.title', {'area': widget.areaName})),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(child: _countPill(context)),
            const SizedBox(height: 12),
            Text(tr(context, 'confirm.${widget.action}.hint'),
                style: body, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            // the list of doors, folded, inside a box with a border so it's clear it can be
            // unfolded
            ExpansionTile(
              leading: Icon(Icons.checklist, color: colors.onSurface),
              tilePadding: const EdgeInsets.symmetric(horizontal: 12),
              childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              shape: _boxShape(colors),
              collapsedShape: _boxShape(colors),
              backgroundColor: colors.surfaceContainerLow,
              collapsedBackgroundColor: colors.surfaceContainerLow,
              title: Text(
                trf(context, 'select.choose',
                    {'n': '${_selected.length}', 'total': '${widget.doors.length}'}),
                style: text.labelLarge?.copyWith(color: colors.onSurface),
              ),
              subtitle: Text(tr(context, 'select.hint'),
                  style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
              children: <Widget>[
                CheckboxListTile(
                  tristate: true,
                  value: _allValue,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(tr(context, 'select.all')),
                  onChanged: (_) => _toggleAll(),
                ),
                const Divider(height: 1),
                // scrolls if the area has many doors (e.g. the whole building)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView(
                    shrinkWrap: true,
                    children: <Widget>[
                      for (final AreaDoor door in widget.doors)
                        CheckboxListTile(
                          value: _selected.contains(door.id),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          // door icon and its name
                          title: Row(
                            children: <Widget>[
                              Icon(Icons.door_front_door, size: 18, color: colors.onSurface),
                              const SizedBox(width: 6),
                              Flexible(child: PlaceName(nameDoor, door.id)),
                            ],
                          ),
                          // between which two areas it is ("Exterior ⟷ Parking") and its
                          // current state, to decide whether to leave it out
                          subtitle: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              if (door.from != null && door.to != null)
                                DoorEnds(from: door.from!, to: door.to!, style: text.bodySmall)
                              else
                                PlaceName(nameArea, door.spaceId, style: text.bodySmall),
                              StateChip(doorStyle(door.state, door.closed), compact: true),
                            ],
                          ),
                          onChanged: (bool? checked) => _toggle(door, checked),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(), // null: cancelled
          child: Text(tr(context, 'cancel')),
        ),
        TextButton(
          // disabled if no door is checked
          onPressed: _selected.isEmpty
              ? null
              : () => Navigator.of(context).pop(<String>[
                    for (final AreaDoor door in widget.doors)
                      if (_selected.contains(door.id)) door.id,
                  ]),
          child: Text(tr(context, 'action.${widget.action}')),
        ),
      ],
    );
  }
}
