import 'package:acs_ui/settings/acs_theme.dart';
import 'package:acs_ui/state/favorites.dart';
import 'package:acs_ui/widgets/favorites_widgets.dart';
import 'package:acs_ui/settings/l10n.dart';
import 'package:acs_ui/state/names.dart';
import 'package:acs_ui/widgets/state_labels.dart';
import 'package:acs_ui/data/tree.dart';
import 'package:material_ui/material_ui.dart';

// Pieces of the screens of the areas (ScreenPartition and ScreenSpace), as in the prototype:
// the card of the current area, the title of a section, the list of the sub areas and the
// card of a door

// "Contains", "Access doors": icon and title above a section
class SectionTitle extends StatelessWidget {
  final IconData icon;
  final String text;

  const SectionTitle({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 20, color: colors.onSurface),
          const SizedBox(width: 8),
          Text(text,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: colors.onSurface)),
        ],
      ),
    );
  }
}

// small text in capitals above a name: "PARTITION", "SPACE", "DOOR"
Widget kindLabel(BuildContext context, String kind) => Text(
      tr(context, 'kind.$kind').toUpperCase(),
      style: Theme.of(context)
          .textTheme
          .labelSmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    );

// ⋮ menu of an area: rename it (the name shown, the id doesn't change)
class AreaMenu extends StatelessWidget {
  final String areaId;

  const AreaMenu({super.key, required this.areaId});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: tr(context, 'more_actions'),
      onSelected: (_) => showRenameDialog(context, nameArea, areaId),
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: "rename",
          child: ListTile(
              leading: const Icon(Icons.edit_outlined), title: Text(tr(context, 'rename.title'))),
        ),
      ],
    );
  }
}

// Card of the area of the screen: icon, kind, name, state, how many of its doors are locked,
// and the buttons to lock / unlock all its doors. The same card for the building and for the
// rest of partitions and spaces
class AreaSummaryCard extends StatelessWidget {
  final Area area;
  final String kind; // kindPartition or kindSpace
  final void Function(String action) onAreaAction; // "lock" or "unlock"

  const AreaSummaryCard({
    super.key,
    required this.area,
    required this.kind,
    required this.onAreaAction,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    // a space has its doors, a partition the doors of all its sub areas
    final String lockLabel = kind == kindSpace ? 'action.lock_space' : 'action.lock_all';
    final String unlockLabel = kind == kindSpace ? 'action.unlock' : 'action.unlock_all';
    return Container(
      decoration: outlinedCard(context),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 24,
                backgroundColor: colors.primaryContainer,
                foregroundColor: colors.onPrimaryContainer,
                child: Icon(kindIcon(kind)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    kindLabel(context, kind),
                    GestureDetector(
                      onLongPress: () => showRenameDialog(context, nameArea, area.id),
                      child: PlaceName(nameArea, area.id,
                          style: text.titleLarge?.copyWith(color: colors.onSurface)),
                    ),
                  ],
                ),
              ),
              StateChip(areaStyle(area.state)),
              AreaMenu(areaId: area.id),
            ],
          ),
          // how many doors there are, and how many locked and unlocked. Nothing without doors
          if (area.doorsTotal > 0)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: DoorsCount(locked: area.doorsLocked, total: area.doorsTotal),
            ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceEvenly,
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton.icon(
                icon: const Icon(Icons.lock_open, size: 18),
                label: Text(tr(context, unlockLabel)),
                onPressed: () => onAreaAction("unlock"),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.lock, size: 18),
                label: Text(tr(context, lockLabel)),
                onPressed: () => onAreaAction("lock"),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Count of the doors of an area with icons and numbers instead of a sentence:
//   [door] 4   [lock] 3   [open lock] 1
// with the same colors as the labels of the states (red locked, grey unlocked). A long press
// (or the mouse over it) shows the sentence, e.g. "3 of 4 doors locked"
class DoorsCount extends StatelessWidget {
  final int locked;
  final int total;

  const DoorsCount({super.key, required this.locked, required this.total});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: trf(context, 'summary.doors', {'locked': '$locked', 'total': '$total'}),
      child: Row(
        children: <Widget>[
          _count(context, Icons.door_front_door, total, Colors.transparent, colors.onSurface,
              border: colors.outline),
          const SizedBox(width: 8),
          _count(context, Icons.lock, locked, colors.errorContainer, colors.onErrorContainer),
          const SizedBox(width: 8),
          _count(context, Icons.lock_open, total - locked, colors.secondaryContainer,
              colors.onSecondaryContainer),
        ],
      ),
    );
  }

  // a pill with an icon and a number
  Widget _count(BuildContext context, IconData icon, int n, Color background, Color foreground,
      {Color? border}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: border == null ? null : Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: 4),
          Text('$n',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: foreground)),
        ],
      ),
    );
  }
}

// List of the sub areas of a partition: icon, kind, name, state and an arrow. Tap to open it,
// long press to rename it
class AreaChildrenList extends StatelessWidget {
  final List<Area> areas;
  final void Function(Area area) onOpen;

  const AreaChildrenList({super.key, required this.areas, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    // Material and not Container, so the ripple of the rows is seen on the white background
    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.outline),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: <Widget>[
            for (int i = 0; i < areas.length; i++) ...<Widget>[
              if (i > 0) const Divider(indent: 16, endIndent: 16, height: 1),
              _row(context, areas[i]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Area area) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String kind = area is Partition ? kindPartition : kindSpace;
    return InkWell(
      onTap: () => onOpen(area),
      onLongPress: () => showRenameDialog(context, nameArea, area.id),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
        child: Row(
          children: <Widget>[
            Icon(kindIcon(kind), color: colors.onSurfaceVariant),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  kindLabel(context, kind),
                  PlaceName(nameArea, area.id,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: colors.onSurface, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            StateChip(areaStyle(area.state), compact: true),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, color: colors.onSurface),
          ],
        ),
      ),
    );
  }
}

// "Exterior ⟷ Parking": the two areas that a door connects, with their shown names
class DoorEnds extends StatelessWidget {
  final String from;
  final String to;
  final TextStyle? style;

  const DoorEnds({super.key, required this.from, required this.to, this.style});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CustomNames.instance,
      builder: (BuildContext context, Widget? child) => Text(
        '${placeName(context, nameArea, from)} ⟷ ${placeName(context, nameArea, to)}',
        style: style,
      ),
    );
  }
}

// Card of a door in the screen of its space: icon with the color of its state, name, the
// areas it connects, state, star, ⋮ menu (unlock shortly, rename), and the two main actions:
// open / close (depending on whether it's closed) and lock / unlock (depending on whether
// it's locked). The buttons are always enabled: if the action can't be done, the server says
// why and the app shows it
class DoorCard extends StatelessWidget {
  final Door door;
  final String spaceId;
  final void Function(String action) onAction;

  const DoorCard(
      {super.key, required this.door, required this.spaceId, required this.onAction});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final StateStyle style = doorStyle(door.state, door.closed);
    final ({Color background, Color foreground, Color? border}) tone =
        toneColors(context, style.tone);
    final bool locked = door.state == "locked";
    return Container(
      decoration: outlinedCard(context),
      padding: const EdgeInsets.fromLTRB(16, 16, 4, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 20,
                backgroundColor: tone.background,
                foregroundColor: tone.foreground,
                child: const Icon(Icons.door_front_door),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onLongPress: () => showRenameDialog(context, nameDoor, door.id),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      kindLabel(context, kindDoor),
                      PlaceName(nameDoor, door.id,
                          style: text.titleMedium?.copyWith(color: colors.onSurface)),
                      if (door.from != null && door.to != null)
                        DoorEnds(
                          from: door.from!,
                          to: door.to!,
                          style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
              ),
              StateChip(style),
              // the door is shown in the screen of this space, saved to navigate here
              FavoriteStar(Favorite(kindDoor, door.id, spaceId: spaceId)),
              _menu(context),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Wrap(
              alignment: WrapAlignment.spaceEvenly,
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                FilledButton.icon(
                  icon: const Icon(Icons.door_front_door, size: 18),
                  label: Text(tr(context, door.closed ? 'action.open' : 'action.close')),
                  onPressed: () => onAction(door.closed ? "open" : "close"),
                ),
                OutlinedButton.icon(
                  icon: Icon(locked ? Icons.lock_open : Icons.lock, size: 18),
                  label: Text(tr(context, locked ? 'action.unlock' : 'action.lock')),
                  onPressed: () => onAction(locked ? "unlock" : "lock"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // the less used actions: unlock shortly and rename (not an action of the server)
  Widget _menu(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: tr(context, 'more_actions'),
      onSelected: (String action) {
        if (action == "rename") {
          showRenameDialog(context, nameDoor, door.id);
        } else {
          onAction(action);
        }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: "unlock_shortly",
          child: ListTile(
              leading: const Icon(Icons.timer),
              title: Text(tr(context, 'action.unlock_shortly'))),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<String>(
          value: "rename",
          child: ListTile(
              leading: const Icon(Icons.edit_outlined), title: Text(tr(context, 'rename.title'))),
        ),
      ],
    );
  }
}
