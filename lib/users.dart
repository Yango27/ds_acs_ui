import 'package:material_ui/material_ui.dart';
import 'package:logging/logging.dart';

final Logger _logger = Logger('Users');

// Users of the backend, hardcoded for the demo, to show what each one can and cannot do.
// IMPORTANT: they must match DirectoryUsers.java of the backend (acs_students). If a group
// changes there, change it here too.
// This is only a DESCRIPTION shown in ScreenUsers: who really allows or denies an action is
// the backend, with the credential and the date / time sent in each request

const List<String> allActions = <String>["open", "close", "lock", "unlock", "unlock_shortly"];

// Permissions of a group of users (UserGroup + Schedule of the backend)
class UserGroupInfo {
  final String key; // translation: group.<key>
  final Color color; // avatar color
  final Set<String> actions; // allowed actions
  final Set<int> weekdays; // DateTime.monday (1) ... DateTime.sunday (7)
  final int? startSecond; // hours, in seconds since 0:00. null: no schedule at all
  final int? endSecond;
  final DateTime? startDay; // period, both days included
  final DateTime? endDay;
  final List<String> areas; // ids of the areas whose doors are allowed

  const UserGroupInfo({
    required this.key,
    required this.color,
    required this.actions,
    required this.weekdays,
    required this.startSecond,
    required this.endSecond,
    required this.startDay,
    required this.endDay,
    required this.areas,
  });

  bool get hasPermissions => actions.isNotEmpty && startSecond != null;

  // same check as Schedule.canSendRequests of the backend: date in the period, weekday and hour
  bool inSchedule(DateTime t) {
    if (!hasPermissions) {
      return false;
    }
    final DateTime day = DateTime(t.year, t.month, t.day);
    final bool validDate = !day.isBefore(startDay!) && !day.isAfter(endDay!);
    final int second = t.hour * 3600 + t.minute * 60 + t.second;
    final bool validHour = second >= startSecond! && second <= endSecond!;
    return validDate && validHour && weekdays.contains(t.weekday);
  }
}

int _hour(int h, [int m = 0, int s = 0]) => h * 3600 + m * 60 + s;

final UserGroupInfo groupAdmin = UserGroupInfo(
  key: "admin",
  color: Colors.deepPurple,
  actions: allActions.toSet(),
  weekdays: <int>{1, 2, 3, 4, 5, 6, 7},
  startSecond: _hour(0),
  endSecond: _hour(23, 59, 59),
  startDay: DateTime(2026, 1, 1),
  endDay: DateTime(2100, 1, 1),
  areas: <String>["building"],
);

final UserGroupInfo groupManagers = UserGroupInfo(
  key: "managers",
  color: Colors.blue,
  actions: allActions.toSet(),
  weekdays: <int>{1, 2, 3, 4, 5, 6},
  startSecond: _hour(8),
  endSecond: _hour(20),
  startDay: DateTime(2026, 9, 1),
  endDay: DateTime(2027, 3, 1),
  areas: <String>["building"],
);

final UserGroupInfo groupEmployees = UserGroupInfo(
  key: "employees",
  color: Colors.teal,
  actions: <String>{"unlock_shortly", "open", "close"},
  weekdays: <int>{1, 2, 3, 4, 5},
  startSecond: _hour(9),
  endSecond: _hour(17),
  startDay: DateTime(2026, 9, 1),
  endDay: DateTime(2027, 3, 1),
  areas: <String>["ground_floor", "floor1", "exterior", "stairs"], // all but the parking
);

final UserGroupInfo groupBlank = UserGroupInfo(
  key: "blank",
  color: Colors.grey,
  actions: <String>{},
  weekdays: <int>{},
  startSecond: null,
  endSecond: null,
  startDay: null,
  endDay: null,
  areas: <String>[],
);

// groups in the order they are shown
final List<UserGroupInfo> userGroups = <UserGroupInfo>[
  groupAdmin,
  groupManagers,
  groupEmployees,
  groupBlank,
];

class AppUser {
  final String name;
  final String credential;
  final UserGroupInfo group;

  const AppUser(this.name, this.credential, this.group);
}

final List<AppUser> appUsers = <AppUser>[
  AppUser("Ana", "11343", groupAdmin),
  AppUser("Manel", "95783", groupManagers),
  AppUser("Marta", "05827", groupManagers),
  AppUser("Ernest", "74984", groupEmployees),
  AppUser("Eulalia", "43295", groupEmployees),
  AppUser("Bernat", "12345", groupBlank),
  AppUser("Blai", "77532", groupBlank),
];

// User the app acts as. Singleton: CurrentUser.instance. Ana (admin) every time the app
// starts. requests.dart sends its credential
class CurrentUser extends ChangeNotifier {
  static final CurrentUser instance = CurrentUser._();

  CurrentUser._();

  AppUser _user = appUsers.first; // Ana

  AppUser get user => _user;

  void set(AppUser user) {
    _user = user;
    _logger.info("User: ${user.name} (${user.group.key})");
    notifyListeners();
  }
}
