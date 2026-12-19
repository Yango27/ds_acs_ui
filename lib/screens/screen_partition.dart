import 'package:acs_ui/screens/area_refresh.dart';
import 'package:acs_ui/widgets/acs_header.dart';
import 'package:acs_ui/widgets/app_drawer.dart';
import 'package:acs_ui/actions/area_action.dart';
import 'package:acs_ui/widgets/area_widgets.dart';
import 'package:acs_ui/state/favorites.dart';
import 'package:acs_ui/widgets/favorites_widgets.dart';
import 'package:acs_ui/settings/l10n.dart';
import 'package:acs_ui/state/names.dart';
import 'package:acs_ui/widgets/propped_banner.dart';
import 'package:acs_ui/state/recent_areas.dart';
import 'package:acs_ui/widgets/search.dart';
import 'package:acs_ui/widgets/server_error.dart';
import 'package:acs_ui/state/sim_time.dart';
import 'package:acs_ui/screens/screen_space.dart';
import 'package:acs_ui/screens/screen_users.dart';
import 'package:acs_ui/data/tree.dart';
import 'package:material_ui/material_ui.dart';

//defines how the screen of a partition looks like
class ScreenPartition extends StatefulWidget {
  final String id;

  const ScreenPartition({super.key, required this.id});

  @override
  State<ScreenPartition> createState() => _ScreenPartitionState();
}

// The loading of the area (futureTree) and when it's refreshed are in AreaRefresh
// (area_refresh.dart), shared with ScreenSpace
class _ScreenPartitionState extends State<ScreenPartition>
    with AreaRefresh<ScreenPartition> {
  @override
  String get areaId => widget.id;

  bool get _isHome => widget.id == "building";

  @override
  void initState() {
    super.initState(); // AreaRefresh asks the server for the area
    // remember it as last accessed area (building is the home screen, it's not recorded).
    // After the first frame: notifying during the build of the new screen would rebuild the
    // drawer of the previous one in the middle of a build, and Flutter doesn't allow it
    if (!_isHome) {
      WidgetsBinding.instance.addPostFrameCallback(
          (_) => RecentAreas.instance.visit(kindPartition, widget.id));
    }
  }

  // locks or unlocks all the doors of this area, asking for confirmation first and showing
  // the result (see area_action.dart). The changes are in the server: then it's refreshed
  Future<void> _areaAction(String action, int doorsTotal) => runAreaAction(context,
      action: action, areaId: widget.id, doorsTotal: doorsTotal, onDone: refresh);

  // coming back, AreaRefresh refreshes this screen (didPopNext)
  void _navigateDown(Area area) {
    final Widget screen =
        area is Partition ? ScreenPartition(id: area.id) : ScreenSpace(id: area.id);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (context) => screen));
  }

  // Header of the screen (acs_header.dart):
  //  - home (building): menu button that opens the drawer, reload, avatar of the current user,
  //    big title, subtitle and the search bar
  //  - the rest: back arrow, title, reload, search, star to make the area favorite and home
  //    button
  // Long press on the title to rename the area
  Widget _header(Area root) {
    final Widget title = GestureDetector(
      onLongPress: () => showRenameDialog(context, nameArea, root.id),
      child: PlaceName(nameArea, root.id),
    );
    if (_isHome) {
      return AcsHeader(
        large: true,
        // Builder: the context of the Scaffold, to open its drawer
        leading: Builder(
          builder: (BuildContext context) => IconButton(
            icon: const Icon(Icons.menu),
            tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: title,
        // the current user, as an avatar at the top right corner (tap it to change it)
        actions: <Widget>[ReloadButton(onReload: refresh), const CurrentUserButton()],
        subtitle: Text(tr(context, 'app.subtitle')),
        bottom: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Breadcrumbs(areaId: widget.id),
            const SizedBox(height: 12),
            const SearchBarButton(),
          ],
        ),
      );
    }
    return AcsHeader(
      leading: const BackButton(),
      title: title,
      actions: <Widget>[
        ReloadButton(onReload: refresh),
        const SearchButton(),
        FavoriteStar(Favorite(kindPartition, widget.id)),
        const HomeButton(),
      ],
      bottom: Breadcrumbs(areaId: widget.id),
    );
  }

  @override
  Widget build(BuildContext context) {
  // future with listview
  // https://medium.com/nonstopio/flutter-future-builder-with-list-view-builder-d7212314e8c9
    return FutureBuilder<Tree>(
      future: futureTree,
      builder: (context, snapshot) {
        // anonymous function
        if (snapshot.hasData) {
          final Area root = snapshot.data!.root;
          // icon of the section: the one of the kind of the sub areas (partitions or spaces)
          final bool onlySpaces =
              root.children.isNotEmpty && root.children.every((dynamic a) => a is Space);
          return Scaffold(
            // side menu, only in the home screen. Not const on purpose, see AppDrawer
            drawer: _isHome ? AppDrawer() : null,
            body: Column(
              children: <Widget>[
                _header(root),
                // strip, only while the time is simulated (sim_time.dart)
                const TimeBanner(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                    children: <Widget>[
                      // shortcut to the propped doors inside this area, only if there is any
                      ProppedDoorsBanner(
                          doors: snapshot.data!.proppedDoors, currentAreaId: widget.id),
                      AreaSummaryCard(
                        area: root,
                        kind: kindPartition,
                        onAreaAction: (String action) => _areaAction(action, root.doorsTotal),
                      ),
                      if (root.children.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 28),
                        SectionTitle(
                          icon: onlySpaces ? Icons.location_on_outlined : Icons.domain,
                          text: tr(context, 'section.contains'),
                        ),
                        AreaChildrenList(
                          areas: <Area>[for (final dynamic a in root.children) a as Area],
                          onOpen: _navigateDown,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        } else if (snapshot.hasError) {
          // only if the first request fails: a failed refresh keeps the last data
          return ServerErrorView(areaId: widget.id, onRetry: refresh);
        }
        // By default, show a progress indicator
        return Container(
            height: MediaQuery.of(context).size.height,
            color: Theme.of(context).colorScheme.surface, // white, or dark in dark mode
            child: const Center(
              child: CircularProgressIndicator(),
            ));
      },
    );
  }
}
