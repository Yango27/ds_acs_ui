import 'package:acs_ui/widgets/acs_header.dart';
import 'package:acs_ui/settings/acs_theme.dart';
import 'package:acs_ui/settings/l10n.dart';
import 'package:acs_ui/widgets/language_button.dart';
import 'package:acs_ui/state/names.dart';
import 'package:acs_ui/state/sim_time.dart';
import 'package:acs_ui/widgets/state_labels.dart';
import 'package:acs_ui/state/users.dart';
import 'package:material_ui/material_ui.dart';

// Screen to choose the user the app acts as, opened from "Change user" in the drawer.
// For each group of users (users.dart) it shows what they can and cannot do: actions, days,
// hours, period and areas, and whether they are within their schedule at the date / time that
// will be used (real or simulated, the control is at the top).
// Choosing a user goes to the main screen (building), without a way back to this screen. The
// back arrow goes back to the main screen keeping the current user.
// Same look as the rest of the app: black header and a card with a border for each group.
// It has no drawer, that's why the language can be changed here from the header
class ScreenUsers extends StatelessWidget {
  const ScreenUsers({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: <Widget>[
          AcsHeader(
            // opened from the drawer: back to the main screen without changing the user
            leading: Navigator.of(context).canPop() ? const BackButton() : null,
            title: Text(tr(context, 'users.title')),
            actions: const <Widget>[LanguageButton()],
          ),
          Expanded(
            child: ListenableBuilder(
              // the schedule indicators depend on the time, and the check mark on the user
              listenable:
                  Listenable.merge(<Listenable>[SimulatedTime.instance, CurrentUser.instance]),
              builder: (BuildContext context, Widget? child) {
                final DateTime now = SimulatedTime.instance.now();
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  children: <Widget>[
                    Container(
                      decoration: outlinedCard(context),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              const Icon(Icons.schedule, size: 20),
                              const SizedBox(width: 8),
                              Text(tr(context, 'time.title'),
                                  style: Theme.of(context).textTheme.titleMedium),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const TimeControl(),
                        ],
                      ),
                    ),
                    for (final UserGroupInfo group in userGroups) ...<Widget>[
                      const SizedBox(height: 12),
                      _groupCard(context, group, now),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _groupCard(BuildContext context, UserGroupInfo group, DateTime now) {
    return Container(
      decoration: outlinedCard(context),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _groupHeader(context, group, now),
          const SizedBox(height: 8),
          _groupPermissions(context, group),
          const SizedBox(height: 8),
          const Divider(height: 1),
          for (final AppUser user in appUsers)
            if (user.group == group) _userTile(context, user),
        ],
      ),
    );
  }

  // name of the group and whether it can act now (with the real or simulated time)
  Widget _groupHeader(BuildContext context, UserGroupInfo group, DateTime now) {
    final StateStyle status;
    if (!group.hasPermissions) {
      status = const StateStyle('users.none', Icons.block, StateTone.outlined);
    } else if (group.inSchedule(now)) {
      status = const StateStyle('users.in_schedule', Icons.check_circle_outline, StateTone.neutral);
    } else {
      status = const StateStyle('users.out_schedule', Icons.schedule, StateTone.warning);
    }
    return Row(
      children: <Widget>[
        // the color of the group, the same as the avatars of its users
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: group.color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            tr(context, 'group.${group.key}'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        StateChip(status, compact: true),
      ],
    );
  }

  // what the users of the group can do: each action with ✓ or ✗, days, hours, period, areas
  Widget _groupPermissions(BuildContext context, UserGroupInfo group) {
    final TextStyle? detail = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: <Widget>[
            for (final String action in allActions)
              _actionPermission(context, action, group.actions.contains(action)),
          ],
        ),
        if (group.hasPermissions) ...<Widget>[
          const SizedBox(height: 6),
          Text('📅 ${_daysText(context, group)}  ·  🕐 ${_hoursText(group)}', style: detail),
          Text('${tr(context, 'users.period')}: ${_date(group.startDay!)} – ${_date(group.endDay!)}',
              style: detail),
          Text(
              '${tr(context, 'users.areas')}: '
              '${group.areas.map((String id) => placeName(context, nameArea, id)).join(', ')}',
              style: detail),
        ],
      ],
    );
  }

  Widget _actionPermission(BuildContext context, String action, bool allowed) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color color = allowed ? colors.onSurface : colors.outline;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(allowed ? Icons.check : Icons.close, size: 16, color: color),
        const SizedBox(width: 2),
        Text(
          tr(context, 'action.$action'),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: color,
                decoration: allowed ? null : TextDecoration.lineThrough,
              ),
        ),
      ],
    );
  }

  Widget _userTile(BuildContext context, AppUser user) {
    final bool current = user.credential == CurrentUser.instance.user.credential;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: user.group.color,
        foregroundColor: Colors.white,
        child: Text(user.name[0]),
      ),
      title: Text(user.name),
      subtitle: Text('ID ${user.credential}'),
      trailing: current
          ? Tooltip(
              message: tr(context, 'users.current'),
              child: Icon(Icons.check_circle, color: Theme.of(context).colorScheme.onSurface),
            )
          : const Icon(Icons.chevron_right),
      onTap: () {
        CurrentUser.instance.set(user);
        // to the main screen, removing all the screens (no way back here)
        goHome(context);
      },
    );
  }

  String _daysText(BuildContext context, UserGroupInfo group) {
    final Set<int> days = group.weekdays;
    if (days.length == 7) {
      return tr(context, 'days.all');
    } else if (days.length == 5 && days.containsAll(<int>[1, 2, 3, 4, 5])) {
      return tr(context, 'days.mon_fri');
    } else if (days.length == 6 && days.containsAll(<int>[1, 2, 3, 4, 5, 6])) {
      return tr(context, 'days.mon_sat');
    }
    return (days.toList()..sort()).map((int d) => tr(context, 'day.$d')).join(', ');
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  String _time(int seconds) => '${_two(seconds ~/ 3600)}:${_two(seconds % 3600 ~/ 60)}';

  String _hoursText(UserGroupInfo group) =>
      '${_time(group.startSecond!)}–${_time(group.endSecond!)}';

  String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';
}

// Avatar of the current user, at the top right corner of the header of the main screen: its
// initial on the color of its group, with a white ring so it stands out on the black header.
// The mouse over it (or a long press) shows the name and the group, and tapping it opens
// ScreenUsers to change it (with a back arrow to return without changing it)
class CurrentUserButton extends StatelessWidget {
  const CurrentUserButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CurrentUser.instance,
      builder: (BuildContext context, Widget? child) {
        final AppUser user = CurrentUser.instance.user;
        return IconButton(
          tooltip: '${user.name} · ${tr(context, 'group.${user.group.key}')}',
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (BuildContext context) => const ScreenUsers())),
          icon: Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: CircleAvatar(
              radius: 15,
              backgroundColor: user.group.color,
              foregroundColor: Colors.white,
              child: Text(user.name[0],
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          ),
        );
      },
    );
  }
}
