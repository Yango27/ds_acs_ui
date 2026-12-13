import 'package:acs_ui/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:logging/logging.dart';

final Logger _logger = Logger('CustomNames');

// What is SHOWN for an area or a door, separated from its id, that is what the backend uses.
// The id is never changed: requests always use it (get_children?room1, doorId=D3...).
// Name shown, in order of priority:
//  1. the custom name given by the user (the same in all the languages)
//  2. areas: the translated name of the place (l10n.dart, keys "place.<id>")
//  3. the id itself (doors, and areas without translation, e.g. new ones in the backend)

// kinds of name, areas and doors are separated in case an area and a door have the same id
const String nameArea = "area";
const String nameDoor = "door";

// Names given by the user. Singleton: CustomNames.instance. Only kept while the app runs.
// It's a ChangeNotifier: the PlaceName widgets listen to it, so a new name appears at once
// in all the screens, the favorites and the drawer
class CustomNames extends ChangeNotifier {
  static final CustomNames instance = CustomNames._();

  CustomNames._();

  final Map<String, String> _names = <String, String>{}; // "area/room1" -> "Meeting room"

  String _key(String kind, String id) => "$kind/$id";

  String? get(String kind, String id) => _names[_key(kind, id)];

  // an empty name removes the custom one, so the default name is shown again
  void setName(String kind, String id, String name) {
    final String trimmed = name.trim();
    _logger.info("Name of $kind $id: ${trimmed.isEmpty ? '(default)' : trimmed}");
    if (trimmed.isEmpty) {
      _names.remove(_key(kind, id));
    } else {
      _names[_key(kind, id)] = trimmed;
    }
    notifyListeners();
  }
}

// name without the custom one: translated place name for areas, id for doors
String defaultPlaceName(BuildContext context, String kind, String id) =>
    kind == nameArea ? trOr(context, 'place.$id', id) : id;

// name of the kind of element, translated, to put before its name in the lists:
// "Partition Ground floor", "Space Room 1", "Door D3". kind: kindPartition, kindSpace, kindDoor
String kindPrefix(BuildContext context, String kind) => '${tr(context, 'kind.$kind')} ';

// name to show: the custom one if there is, if not the default one
String placeName(BuildContext context, String kind, String id) =>
    CustomNames.instance.get(kind, id) ?? defaultPlaceName(context, kind, id);

// Text with the name of an area or a door, rebuilt when its custom name changes.
// prefix: e.g. "Partition " in the lists (see kindPrefix)
class PlaceName extends StatelessWidget {
  final String kind;
  final String id;
  final String prefix;
  final TextStyle? style;

  const PlaceName(this.kind, this.id, {super.key, this.prefix = '', this.style});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CustomNames.instance,
      builder: (BuildContext context, Widget? child) =>
          Text('$prefix${placeName(context, kind, id)}', style: style),
    );
  }
}

// Dialog to give a custom name to an area or a door.
// Save with an empty field, or Restore default, goes back to the default name
Future<void> showRenameDialog(BuildContext context, String kind, String id) async {
  final String? result = await showDialog<String>(
    context: context,
    builder: (BuildContext context) => _RenameDialog(kind: kind, id: id),
  );
  if (result != null) {
    // null: cancelled. Empty: restore the default name
    CustomNames.instance.setName(kind, id, result);
  }
}

// Stateful so that the TextEditingController is disposed when the dialog is closed,
// not before (it's still used during the closing animation)
class _RenameDialog extends StatefulWidget {
  final String kind;
  final String id;

  const _RenameDialog({required this.kind, required this.id});

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    // starts with the current custom name, empty if there isn't one
    _controller =
        TextEditingController(text: CustomNames.instance.get(widget.kind, widget.id) ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final NavigatorState navigator = Navigator.of(context);
    return AlertDialog(
      title: Text(tr(context, 'rename.title')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: tr(context, 'rename.label'),
          // the default name, shown when the field is empty
          hintText: defaultPlaceName(context, widget.kind, widget.id),
          // the real id, the one the backend uses
          helperText: 'ID: ${widget.id}',
        ),
        onSubmitted: (String value) => navigator.pop(value),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => navigator.pop(), // null: nothing changes
          child: Text(tr(context, 'cancel')),
        ),
        TextButton(
          onPressed: () => navigator.pop(''), // empty: default name
          child: Text(tr(context, 'rename.reset')),
        ),
        FilledButton(
          onPressed: () => navigator.pop(_controller.text),
          child: Text(tr(context, 'save')),
        ),
      ],
    );
  }
}
