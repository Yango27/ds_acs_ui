import 'package:acs_ui/screens/area_refresh.dart';
import 'package:acs_ui/widgets/acs_header.dart';
import 'package:acs_ui/actions/action_errors.dart';
import 'package:acs_ui/actions/area_action.dart';
import 'package:acs_ui/widgets/area_widgets.dart';
import 'package:acs_ui/state/favorites.dart';
import 'package:acs_ui/widgets/favorites_widgets.dart';
import 'package:acs_ui/settings/l10n.dart';
import 'package:acs_ui/state/names.dart';
import 'package:acs_ui/widgets/propped_banner.dart';
import 'package:acs_ui/state/recent_areas.dart';
import 'package:acs_ui/data/requests.dart';
import 'package:acs_ui/widgets/search.dart';
import 'package:acs_ui/widgets/server_error.dart';
import 'package:acs_ui/state/sim_time.dart';
import 'package:acs_ui/data/tree.dart';
import 'package:material_ui/material_ui.dart';
import 'package:logging/logging.dart';

final Logger _logger = Logger('ScreenSpace');

//defines how the screen of a space looks like
class ScreenSpace extends StatefulWidget {
  final String id;
  const ScreenSpace({super.key, required this.id});
  @override
  State<ScreenSpace> createState() => _StateScreenSpace();
}

// The loading of the space (futureTree) and when it's refreshed are in AreaRefresh
// (area_refresh.dart), shared with ScreenPartition
class _StateScreenSpace extends State<ScreenSpace> with AreaRefresh<ScreenSpace> {
  @override
  String get areaId => widget.id;

  @override
  void initState() {
    super.initState(); // AreaRefresh asks the server for the space
    // remember it as last accessed area. After the first frame: notifying during the build of
    // the new screen would rebuild the drawer of the previous one in the middle of a build
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => RecentAreas.instance.visit(kindSpace, widget.id));
  }

  // sends an action to a door, shows an error if it couldn't be done, and refreshes: the
  // change is in the server. After an unlock shortly, AreaRefresh asks again 12 s later
  Future<void> _doorAction(String action, String doorId) async {
    _logger.info("$action door $doorId");
    final Map<String, dynamic> answer = await sendAction(action, doorId);
    // remember the door in the recent list of the drawer, with its space to navigate there
    RecentAreas.instance.visit(kindDoor, doorId, spaceId: widget.id);
    if (!mounted) return; // the screen may have been closed while waiting
    showActionResult(context, <dynamic>[answer], subject: placeName(context, nameDoor, doorId));
    refresh();
  }

  // locks or unlocks all the doors of this area, asking for confirmation first and showing
  // the result (see area_action.dart). Then it's refreshed
  Future<void> _areaAction(String action, int doorsTotal) => runAreaAction(context,
      action: action, areaId: widget.id, doorsTotal: doorsTotal, onDone: refresh);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Tree>(
      future: futureTree,
      builder: (context, snapshot) {
        // anonymous function
        if (snapshot.hasData) {
          final Area root = snapshot.data!.root;
          return Scaffold(
            body: Column(
              children: <Widget>[
                // back arrow, name (long press to rename), reload, search, star, home and
                // breadcrumbs
                AcsHeader(
                  leading: const BackButton(),
                  title: GestureDetector(
                    onLongPress: () => showRenameDialog(context, nameArea, root.id),
                    child: PlaceName(nameArea, root.id),
                  ),
                  actions: <Widget>[
                    ReloadButton(onReload: refresh),
                    const SearchButton(),
                    FavoriteStar(Favorite(kindSpace, widget.id)),
                    const HomeButton(),
                  ],
                  bottom: Breadcrumbs(areaId: widget.id),
                ),
                // strip, only while the time is simulated (sim_time.dart)
                const TimeBanner(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                    children: <Widget>[
                      // shortcut to the propped doors of this space, only if there is any
                      ProppedDoorsBanner(
                          doors: snapshot.data!.proppedDoors, currentAreaId: widget.id),
                      AreaSummaryCard(
                        area: root,
                        kind: kindSpace,
                        onAreaAction: (String action) => _areaAction(action, root.doorsTotal),
                      ),
                      if (root.children.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 28),
                        SectionTitle(
                            icon: Icons.door_front_door, text: tr(context, 'section.doors')),
                        for (int i = 0; i < root.children.length; i++) ...<Widget>[
                          if (i > 0) const SizedBox(height: 12),
                          DoorCard(
                            door: root.children[i] as Door,
                            spaceId: widget.id,
                            onAction: (String action) =>
                                _doorAction(action, (root.children[i] as Door).id),
                          ),
                        ],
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
