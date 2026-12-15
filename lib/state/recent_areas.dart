import 'package:acs_ui/state/favorites.dart';
import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';

final Logger _logger = Logger('RecentAreas');

// Areas (partitions and spaces) and doors used recently in the app, most recent first.
// Areas are recorded when their screen is opened, doors when an action is done on them.
// Singleton: RecentAreas.instance. Only kept while the app runs, like the favorites.
// The drawer of the home screen shows them as a list of shortcuts.
// Each one is stored as a Favorite (kind + id, and spaceId for doors, to navigate to the
// screen where the door is), it has exactly the data we need
class RecentAreas extends ChangeNotifier {
  static final RecentAreas instance = RecentAreas._();

  RecentAreas._();

  static const int _maxItems = 3; // only the last ones, the drawer has more sections
  final List<Favorite> _items = <Favorite>[];

  // most recent first, empty if nothing has been used yet
  List<Favorite> get items => List<Favorite>.unmodifiable(_items);

  // called when the screen of an area is opened or an action is done on a door:
  // moves it to the first position. spaceId only for doors
  void visit(String kind, String id, {String? spaceId}) {
    _items.removeWhere((a) => a.kind == kind && a.id == id);
    _items.insert(0, Favorite(kind, id, spaceId: spaceId));
    _logger.fine("Recent: ${_items.map((Favorite f) => f.id).toList()}");
    if (_items.length > _maxItems) {
      _items.removeRange(_maxItems, _items.length);
    }
    notifyListeners();
  }
}
