import 'package:acs_ui/settings/l10n.dart';
import 'package:acs_ui/state/names.dart';
import 'package:acs_ui/screens/screen_space.dart';
import 'package:acs_ui/data/tree.dart';
import 'package:material_ui/material_ui.dart';

// Shortcut to the propped doors inside the area of the current screen.
// Shown only when there is at least one. The server sends them with get_children (field
// propped_doors) and only the ones inside the requested area, so it appears only in the
// screens of the areas that contain the door, and appears / disappears each time the screen
// is refreshed (see AreaRefresh in area_refresh.dart).
// Solid red, the same color as the label "Propped" (StateTone.alarm), so a propped door is
// never confused with an open one (orange).
// Tapping a door opens the screen of its space, unless it's already the current screen
class ProppedDoorsBanner extends StatelessWidget {
  final List<ProppedDoor> doors;
  final String currentAreaId;

  const ProppedDoorsBanner({super.key, required this.doors, required this.currentAreaId});

  @override
  Widget build(BuildContext context) {
    if (doors.isEmpty) {
      return const SizedBox.shrink(); // normally nothing is shown
    }
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colors.error,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.warning, color: colors.onError),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${tr(context, 'propped.title')} (${doors.length})',
                        style: text.titleMedium?.copyWith(color: colors.onError),
                      ),
                    ),
                  ],
                ),
              ),
              for (final ProppedDoor door in doors)
                ListTile(
                  dense: true,
                  textColor: colors.onError,
                  iconColor: colors.onError,
                  leading: const Icon(Icons.door_front_door),
                  title: PlaceName(nameDoor, door.id), // the icon already says it's a door
                  subtitle: PlaceName(nameArea, door.spaceId), // where it is
                  // already in the screen of its space: nothing to navigate to
                  trailing:
                      door.spaceId == currentAreaId ? null : const Icon(Icons.chevron_right),
                  onTap: door.spaceId == currentAreaId
                      ? null
                      : () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (BuildContext context) => ScreenSpace(id: door.spaceId))),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
