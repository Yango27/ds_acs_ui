import 'package:acs_ui/data/area_paths.dart';
import 'package:acs_ui/widgets/area_widgets.dart';
import 'package:acs_ui/state/favorites.dart';
import 'package:acs_ui/settings/l10n.dart';
import 'package:acs_ui/state/names.dart';
import 'package:acs_ui/data/requests.dart';
import 'package:acs_ui/screens/screen_partition.dart';
import 'package:acs_ui/screens/screen_space.dart';
import 'package:acs_ui/widgets/state_labels.dart';
import 'package:acs_ui/data/tree.dart';
import 'package:material_ui/material_ui.dart';

// Star to add or remove a favorite. It listens to Favorites, so all the stars of the same
// favorite change at once. Filled if it's a favorite, only the outline if not. It takes the
// color of where it is: white in the header, dark in the cards
class FavoriteStar extends StatelessWidget {
  final Favorite favorite;

  const FavoriteStar(this.favorite, {super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Favorites.instance,
      builder: (BuildContext context, Widget? child) {
        final bool isFavorite =
            Favorites.instance.isFavorite(favorite.kind, favorite.id);
        return IconButton(
          icon: Icon(isFavorite ? Icons.star : Icons.star_border),
          tooltip: tr(context, isFavorite ? 'fav.remove' : 'fav.add'),
          onPressed: () => Favorites.instance.toggle(favorite),
        );
      },
    );
  }
}

// screen of a favorite or a recent element: its partition or space (a door is in the screen
// of its space)
Widget screenOf(Favorite f) => f.kind == kindPartition
    ? ScreenPartition(id: f.id)
    : ScreenSpace(id: f.kind == kindDoor ? f.spaceId! : f.id);

// current state of a favorite or a recent element. It's not saved with it, it's asked to the
// server with get_children:
//  - area: the state of the root of its tree
//  - door: the door inside the tree of its space (also the areas it connects)
// Returns the style of the state, and for doors the door itself (null if it wasn't found)
Future<(StateStyle?, Door?)> fetchFavoriteState(Favorite f) async {
  if (f.kind == kindDoor) {
    final Tree tree = await getTree(f.spaceId!);
    for (final dynamic child in tree.root.children) {
      final Door door = child as Door;
      if (door.id == f.id) {
        return (doorStyle(door.state, door.closed), door);
      }
    }
    return (null, null);
  }
  final Tree tree = await getTree(f.id);
  return (areaStyle(tree.root.state), null);
}

// One recent element in the drawer: star, kind and name, current state and navigation to its
// screen
class FavoriteTile extends StatefulWidget {
  final Favorite favorite;
  final bool inDrawer;

  const FavoriteTile(this.favorite, {super.key, required this.inDrawer});

  @override
  State<FavoriteTile> createState() => _FavoriteTileState();
}

class _FavoriteTileState extends State<FavoriteTile> {
  late Future<(StateStyle?, Door?)> _futureState;

  @override
  void initState() {
    super.initState();
    _futureState = fetchFavoriteState(widget.favorite);
  }

  // the screen that contains this tile is rebuilt every 2 s by its refresh timer,
  // so we ask the server again for the current state
  @override
  void didUpdateWidget(covariant FavoriteTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    _futureState = fetchFavoriteState(widget.favorite);
  }

  void _open() {
    final NavigatorState navigator = Navigator.of(context);
    if (widget.inDrawer) {
      navigator.pop(); // close the drawer before opening the screen
    }
    navigator.push(
        MaterialPageRoute<void>(builder: (BuildContext context) => screenOf(widget.favorite)));
  }

  @override
  Widget build(BuildContext context) {
    final Favorite f = widget.favorite;
    return ListTile(
      leading: FavoriteStar(f), // tap it to make it favorite or not
      // the kind as an icon before the name, not as a word
      title: Row(
        children: <Widget>[
          KindIcon(f.kind, size: 18),
          const SizedBox(width: 8),
          Flexible(child: PlaceName(f.kind == kindDoor ? nameDoor : nameArea, f.id)),
        ],
      ),
      subtitle: Align(
        alignment: Alignment.centerLeft,
        child: FutureBuilder<(StateStyle?, Door?)>(
          future: _futureState,
          builder: (BuildContext context, AsyncSnapshot<(StateStyle?, Door?)> snapshot) {
            if (snapshot.hasData && snapshot.data!.$1 != null) {
              return StateChip(snapshot.data!.$1!, compact: true);
            } else if (snapshot.hasError) {
              return Text(tr(context, 'state_not_available'),
                  style: const TextStyle(fontSize: 14));
            }
            return const SizedBox.shrink(); // still loading the first time
          },
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: _open,
    );
  }
}

// Card of a favorite in ScreenFavorites, as in the prototype: kind, name, where it is (the area
// that contains it, or the two areas that a door connects) and its current state.
// Tap to open its screen
class FavoriteCard extends StatefulWidget {
  final Favorite favorite;

  const FavoriteCard(this.favorite, {super.key});

  @override
  State<FavoriteCard> createState() => _FavoriteCardState();
}

class _FavoriteCardState extends State<FavoriteCard> {
  late Future<(StateStyle?, Door?)> _futureState;
  late final Future<String?> _futureParent; // the tree doesn't change: asked once

  @override
  void initState() {
    super.initState();
    _futureState = fetchFavoriteState(widget.favorite);
    _futureParent = widget.favorite.kind == kindDoor
        ? Future<String?>.value(null)
        : AreaPaths.instance.parentOf(widget.favorite.id);
  }

  // rebuilt every 2 s by the timer of ScreenFavorites: ask again for the state
  @override
  void didUpdateWidget(covariant FavoriteCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _futureState = fetchFavoriteState(widget.favorite);
  }

  @override
  Widget build(BuildContext context) {
    final Favorite f = widget.favorite;
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final TextStyle? placeStyle = text.bodySmall?.copyWith(color: colors.onSurfaceVariant);
    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (BuildContext context) => screenOf(f))),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FutureBuilder<(StateStyle?, Door?)>(
            future: _futureState,
            builder: (BuildContext context, AsyncSnapshot<(StateStyle?, Door?)> state) {
              final Door? door = state.data?.$2;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // the kind as an icon before the name, not as a word
                  Row(
                    children: <Widget>[
                      KindIcon(f.kind, size: 18, color: colors.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Expanded(
                        child: PlaceName(f.kind == kindDoor ? nameDoor : nameArea, f.id,
                            style: text.titleMedium?.copyWith(color: colors.onSurface)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  // where it is
                  if (f.kind == kindDoor)
                    (door != null && door.from != null && door.to != null)
                        ? DoorEnds(from: door.from!, to: door.to!, style: placeStyle)
                        : PlaceName(nameArea, f.spaceId!, style: placeStyle)
                  else
                    FutureBuilder<String?>(
                      future: _futureParent,
                      builder: (BuildContext context, AsyncSnapshot<String?> parent) =>
                          parent.data == null
                              ? const SizedBox.shrink() // the building, or still loading
                              : PlaceName(nameArea, parent.data!, style: placeStyle),
                    ),
                  const SizedBox(height: 6),
                  if (state.data?.$1 != null)
                    StateChip(state.data!.$1!, compact: true)
                  else if (state.hasError)
                    Text(tr(context, 'state_not_available'), style: placeStyle),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
