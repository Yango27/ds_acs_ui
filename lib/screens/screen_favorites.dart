import 'dart:async';

import 'package:acs_ui/actions/action_errors.dart';
import 'package:acs_ui/data/tree.dart';
import 'package:acs_ui/screens/area_refresh.dart';
import 'package:acs_ui/widgets/acs_header.dart';
import 'package:acs_ui/state/favorites.dart';
import 'package:acs_ui/widgets/favorites_widgets.dart';
import 'package:acs_ui/settings/l10n.dart';
import 'package:acs_ui/state/sim_time.dart';
import 'package:acs_ui/widgets/state_labels.dart';
import 'package:material_ui/material_ui.dart';

// Screen with all the favorites, opened from the drawer: a grid of cards
// (two per row) with the kind, the name, where it is and the current state of each favorite.
// Separated from the drawer.
// Like the other screens, it doesn't ask the server periodically: the states are asked when
// it's opened, when it's visible again (coming back from a favorite), with the reload button,
// and once more after 12 s if a favorite is unlocked shortly (see area_refresh.dart)
class ScreenFavorites extends StatefulWidget {
  const ScreenFavorites({super.key});

  @override
  State<ScreenFavorites> createState() => _ScreenFavoritesState();
}

class _ScreenFavoritesState extends State<ScreenFavorites> implements RouteAware {
  // the state of each favorite, asked to the server. Key: kind/id
  final Map<String, Future<(StateStyle?, Door?)>> _states =
      <String, Future<(StateStyle?, Door?)>>{};
  Timer? _shortlyTimer;

  String _keyOf(Favorite f) => '${f.kind}/${f.id}';

  @override
  void initState() {
    super.initState();
    _askStates();
    _afterLoading();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route is PageRoute) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _shortlyTimer?.cancel();
    super.dispose();
  }

  // a new request for the state of each favorite
  void _askStates() {
    _states.clear();
    for (final Favorite f in Favorites.instance.all) {
      _states[_keyOf(f)] = fetchFavoriteState(f);
    }
  }

  // asks again for all the states. The cards keep showing the last ones meanwhile
  Future<void> _reload() async {
    setState(_askStates);
    await _afterLoading();
  }

  // waits for the answers: a notice if the server didn't answer, and one more request later
  // if a favorite is unlocked shortly
  Future<void> _afterLoading() async {
    bool failed = false;
    bool shortlyUnlocked = false;
    for (final Future<(StateStyle?, Door?)> future in _states.values.toList()) {
      try {
        final (StateStyle? style, Door? door) = await future;
        if (door?.state == "unlocked_shortly" || style?.labelKey == "area.unlocked_shortly") {
          shortlyUnlocked = true;
        }
      } catch (_) {
        failed = true;
      }
    }
    if (!mounted) return;
    if (failed) {
      showInfoMessage(context, tr(context, 'server.unreachable'));
    }
    if (shortlyUnlocked && !(_shortlyTimer?.isActive ?? false)) {
      _shortlyTimer = Timer(afterShortlyUnlocked, _reload);
    }
  }

  // coming back from the screen of a favorite: something may have changed there
  @override
  void didPopNext() => _reload();

  @override
  void didPush() {}

  @override
  void didPop() {}

  @override
  void didPushNext() {}

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: Column(
        children: <Widget>[
          AcsHeader(
            leading: const BackButton(),
            title: Text(tr(context, 'fav.title')),
            actions: <Widget>[ReloadButton(onReload: _reload), const HomeButton()],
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
                                child: FavoriteCard(
                                  f,
                                  // a favorite added meanwhile is asked the first time here
                                  state: _states.putIfAbsent(
                                      _keyOf(f), () => fetchFavoriteState(f)),
                                  key: ValueKey(_keyOf(f)),
                                ),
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
