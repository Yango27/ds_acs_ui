import 'dart:async';

import 'package:acs_ui/acs_header.dart';
import 'package:acs_ui/favorites.dart';
import 'package:acs_ui/favorites_widgets.dart';
import 'package:acs_ui/l10n.dart';
import 'package:acs_ui/sim_time.dart';
import 'package:material_ui/material_ui.dart';

// Screen with all the favorites, opened from the drawer, as in the prototype: a grid of cards
// (two per row) with the kind, the name, where it is and the current state of each favorite.
// Separated from the drawer so that many favorites don't fill it.
// Like the other screens, it's refreshed every 2 s, so the states are always the current ones
class ScreenFavorites extends StatefulWidget {
  const ScreenFavorites({super.key});

  @override
  State<ScreenFavorites> createState() => _ScreenFavoritesState();
}

class _ScreenFavoritesState extends State<ScreenFavorites> {
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    // a rebuild makes each card ask the server again for its state (see FavoriteCard)
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: Column(
        children: <Widget>[
          AcsHeader(
            leading: const BackButton(),
            title: Text(tr(context, 'fav.title')),
            actions: const <Widget>[HomeButton()],
          ),
          const TimeBanner(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              children: <Widget>[
                Text(tr(context, 'fav.hint'),
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: colors.onSurfaceVariant)),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: Favorites.instance,
                  builder: (BuildContext context, Widget? child) {
                    final List<Favorite> favorites = Favorites.instance.all;
                    if (favorites.isEmpty) {
                      return Text(tr(context, 'fav.empty'),
                          style: Theme.of(context).textTheme.bodyLarge);
                    }
                    // two cards per row, whatever the width of the window
                    return LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints constraints) {
                        final double width = (constraints.maxWidth - 12) / 2;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: <Widget>[
                            for (final Favorite f in favorites)
                              SizedBox(
                                width: width,
                                child: FavoriteCard(f, key: ValueKey('${f.kind}/${f.id}')),
                              ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
