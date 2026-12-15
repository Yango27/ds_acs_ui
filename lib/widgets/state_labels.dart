import 'package:acs_ui/state/favorites.dart';
import 'package:acs_ui/settings/l10n.dart';
import 'package:material_ui/material_ui.dart';

// Color family of a state label, the colors are taken from the theme (acs_theme.dart),
// so they work in light and dark mode
enum StateTone {
  neutral, // grey: closed and unlocked, nothing to worry about
  warning, // orange: open, unlocked shortly
  danger, // light red: locked
  alarm, // solid red: propped, it must stand out from the open doors
  outlined, // only a border: partially locked
}

// Text, icon and color family used to show a state in the UI.
// labelKey is translated with tr() when shown. For unknown states it's the state itself,
// and tr() returns it unchanged
class StateStyle {
  final String labelKey;
  final IconData icon;
  final StateTone tone;

  const StateStyle(this.labelKey, this.icon, this.tone);
}

// background and text / icon color of each tone, and the border of the outlined one
({Color background, Color foreground, Color? border}) toneColors(
    BuildContext context, StateTone tone) {
  final ColorScheme colors = Theme.of(context).colorScheme;
  return switch (tone) {
    StateTone.neutral => (
        background: colors.secondaryContainer,
        foreground: colors.onSecondaryContainer,
        border: null
      ),
    StateTone.warning => (
        background: colors.tertiaryContainer,
        foreground: colors.onTertiaryContainer,
        border: null
      ),
    StateTone.danger => (
        background: colors.errorContainer,
        foreground: colors.onErrorContainer,
        border: null
      ),
    StateTone.alarm => (background: colors.error, foreground: colors.onError, border: null),
    StateTone.outlined => (
        background: Colors.transparent,
        foreground: colors.onSurface,
        border: colors.onSurface
      ),
  };
}

// One label per door, the most important of its states, in this order:
//   propped > open > unlocked shortly > locked > closed (and unlocked)
// e.g. an open door that is unlocked shortly shows "Open"
const StateStyle _proppedDoor = StateStyle("door.propped", Icons.warning, StateTone.alarm);
const StateStyle _openDoor = StateStyle("door.open", Icons.lock_open, StateTone.warning);
const Map<String, StateStyle> _closedDoorStyles = {
  "unlocked_shortly": StateStyle("door.unlocked_shortly", Icons.timer, StateTone.warning),
  "locked": StateStyle("door.locked", Icons.lock, StateTone.danger),
  "unlocked": StateStyle("door.closed", Icons.lock_open, StateTone.neutral),
};

// state: lock state sent by the server (States.java), closed: field 'closed'
StateStyle doorStyle(String state, bool closed) {
  if (state == "propped") {
    return _proppedDoor;
  }
  if (!closed) {
    return _openDoor;
  }
  return _closedDoorStyles[state] ?? StateStyle(state, Icons.help_outline, StateTone.neutral);
}

// Summary of the doors inside an area, as sent by the server (GetAreaState.java)
// priority: propped > unlocked shortly > open > locked / unlocked / partial
const Map<String, StateStyle> areaStateStyles = {
  "propped": StateStyle("area.propped", Icons.warning, StateTone.alarm),
  "unlocked_shortly": StateStyle("area.unlocked_shortly", Icons.timer, StateTone.warning),
  "open": StateStyle("area.open", Icons.warning_amber, StateTone.warning),
  "locked": StateStyle("area.locked", Icons.lock, StateTone.danger),
  "unlocked": StateStyle("area.unlocked", Icons.lock_open, StateTone.neutral),
  "partial": StateStyle("area.partial", Icons.indeterminate_check_box, StateTone.outlined),
  "no_doors": StateStyle("area.no_doors", Icons.block, StateTone.neutral),
};

StateStyle areaStyle(String state) =>
    areaStateStyles[state] ?? StateStyle(state, Icons.help_outline, StateTone.neutral);

// icon of each kind of element, the same ones as the prototype
IconData kindIcon(String kind) {
  switch (kind) {
    case kindPartition:
      return Icons.domain;
    case kindSpace:
      return Icons.location_on_outlined;
    default:
      return Icons.door_front_door;
  }
}

// Icon of the kind of an element (partition, space or door), used instead of the word before
// its name in the search, the favorites and the recent list: it takes less space. The word is
// still there as tooltip (mouse over it or long press)
class KindIcon extends StatelessWidget {
  final String kind;
  final double? size;
  final Color? color;

  const KindIcon(this.kind, {super.key, this.size, this.color});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tr(context, 'kind.$kind'),
      child: Icon(kindIcon(kind), size: size, color: color),
    );
  }
}

// Small label with icon and color for a state. compact: the small version used in the lists
// and the favorite cards
class StateChip extends StatelessWidget {
  final StateStyle style;
  final bool compact;

  const StateChip(this.style, {super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final ({Color background, Color foreground, Color? border}) colors =
        toneColors(context, style.tone);
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      padding: compact
          ? const EdgeInsets.fromLTRB(6, 1, 8, 1)
          : const EdgeInsets.fromLTRB(8, 4, 10, 4),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(compact ? 6 : 8),
        border: colors.border == null ? null : Border.all(color: colors.border!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(style.icon, size: compact ? 14 : 16, color: colors.foreground),
          SizedBox(width: compact ? 3 : 4),
          Text(
            tr(context, style.labelKey),
            style: (compact ? text.labelSmall : text.labelLarge)
                ?.copyWith(color: colors.foreground),
          ),
        ],
      ),
    );
  }
}
