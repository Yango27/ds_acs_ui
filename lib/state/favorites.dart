import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';

//manages favorites, how it's defined and stored
final Logger _logger = Logger('Favorites');

// Kinds of favorite. Areas use the same names as the field 'class' of the server JSON
const String kindPartition = "partition";
const String kindSpace = "space";
const String kindDoor = "door";

// An area (partition or space) or a door marked as favorite
class Favorite {
  final String kind;
  final String id;
  // only for doors: the space they give access to. Doors have no screen of their own,
  // they are shown in the screen of this space, so it's where we navigate to
  final String? spaceId;

  const Favorite(this.kind, this.id, {this.spaceId});
}

// All the favorites of the app. Singleton: Favorites.instance.
// They are only kept while the app runs: every execution of the demo starts without favorites.
// It's a ChangeNotifier: widgets inside a ListenableBuilder(listenable: Favorites.instance)
// are rebuilt when a favorite is added or removed, so the stars, the home screen and the
// drawer are always in sync
class Favorites extends ChangeNotifier {
  static final Favorites instance = Favorites._();

  Favorites._();

  final List<Favorite> _items = <Favorite>[];

  // all of them, in the order they were added (the screen of favorites)
  List<Favorite> get all => List<Favorite>.unmodifiable(_items);

  bool isFavorite(String kind, String id) =>
      _items.any((f) => f.kind == kind && f.id == id);

  // adds the favorite if it isn't one, removes it if it is
  void toggle(Favorite favorite) {
    if (isFavorite(favorite.kind, favorite.id)) {
      _items.removeWhere((f) => f.kind == favorite.kind && f.id == favorite.id);
    } else {
      _items.add(favorite);
    }
    _logger.info("Favorites: ${_items.map((Favorite f) => f.id).toList()}");
    notifyListeners();
  }
}
