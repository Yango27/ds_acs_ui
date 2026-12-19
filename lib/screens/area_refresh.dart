import 'dart:async';

import 'package:acs_ui/actions/action_errors.dart';
import 'package:acs_ui/data/requests.dart';
import 'package:acs_ui/data/tree.dart';
import 'package:acs_ui/settings/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:logging/logging.dart';

final Logger _logger = Logger('AreaRefresh');

// Tells each screen when it's visible again because the screen above was closed (didPopNext).
// Registered in the MaterialApp (main.dart). Only full screens (PageRoute): closing a dialog
// or a menu doesn't refresh the screen below
final RouteObserver<PageRoute<dynamic>> routeObserver = RouteObserver<PageRoute<dynamic>>();

// The server changes a door unlocked shortly by itself after 10 s (locked again, or propped if
// it's open), without any request of the app. Its clock checks it once per second, so it
// changes between 10 and 11 s after the unlock: 12 s to ask when it has already changed
const Duration afterShortlyUnlocked = Duration(seconds: 12);

// Loading of the screens of an area (ScreenPartition and ScreenSpace).
// The app doesn't ask the server periodically. The screen asks for its area:
//  - when it's opened
//  - after an action of this app on a door or on the area
//  - when it's visible again, coming back from another screen
//  - with the reload button of the header, to see the changes made by other users
//  - once more after 12 s if it shows something unlocked shortly, because the server
//    changes it by itself
mixin AreaRefresh<T extends StatefulWidget> on State<T> implements RouteAware {
  late Future<Tree> futureTree;
  Timer? _shortlyTimer;

  // the area of the screen
  String get areaId;

  @override
  void initState() {
    super.initState();
    futureTree = _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route is PageRoute) {
      routeObserver.subscribe(this, route); // nothing happens if it was already subscribed
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _shortlyTimer?.cancel();
    super.dispose();
  }

  Future<Tree> _load() async {
    final Tree tree = await getTree(areaId);
    if (mounted) {
      _watchShortlyUnlocked(tree);
    }
    return tree;
  }

  // Asks the server again for the area and redraws the screen. If the server doesn't answer,
  // the screen keeps the last data and shows a notice
  Future<void> refresh() async {
    try {
      final Tree tree = await _load();
      if (!mounted) return;
      // with braces: the callback of setState can't return anything (an arrow would return
      // the Future assigned)
      setState(() {
        futureTree = Future<Tree>.value(tree);
      });
    } catch (e) {
      _logger.warning("Couldn't refresh $areaId: $e");
      if (mounted) {
        showInfoMessage(context, tr(context, 'server.unreachable'));
      }
    }
  }

  // if the screen shows something unlocked shortly, asks once more when the server has
  // changed it. Only one request waiting at a time
  void _watchShortlyUnlocked(Tree tree) {
    if (_shortlyTimer?.isActive ?? false) return;
    if (!_hasShortlyUnlocked(tree)) return;
    _logger.fine("$areaId has something unlocked shortly, refreshing in 12 s");
    _shortlyTimer = Timer(afterShortlyUnlocked, refresh);
  }

  // the area itself, or any of its children: doors in a space, areas in a partition
  bool _hasShortlyUnlocked(Tree tree) {
    if (tree.root.state == "unlocked_shortly") return true;
    for (final dynamic child in tree.root.children) {
      final String state = child is Door ? child.state : (child as Area).state;
      if (state == "unlocked_shortly") return true;
    }
    return false;
  }

  // coming back from a screen opened from this one: something may have changed there
  @override
  void didPopNext() => refresh();

  @override
  void didPush() {}

  @override
  void didPop() {}

  @override
  void didPushNext() {}
}
