import 'package:acs_ui/settings/acs_theme.dart';
import 'package:acs_ui/data/area_paths.dart';
import 'package:acs_ui/settings/l10n.dart';
import 'package:acs_ui/state/names.dart';
import 'package:acs_ui/screens/screen_partition.dart';
import 'package:material_ui/material_ui.dart';

// Header of the screens, as in the prototype: black block with the bottom corners rounded,
// two decorative circles at the top right, a row with the navigation button, the title and
// the actions, and below the breadcrumbs. It replaces the AppBar.
//  - large: the home screen (building), with a big title, a subtitle and the search bar
//  - small: the rest of the screens, the title in the row of the buttons
class AcsHeader extends StatelessWidget {
  final Widget title;
  final bool large;
  final Widget? leading; // back arrow, or the menu button in the home screen
  final List<Widget> actions;
  final Widget? subtitle; // only in the large header
  final Widget? bottom; // below the title: the breadcrumbs, the search bar...

  const AcsHeader({
    super.key,
    required this.title,
    this.large = false,
    this.leading,
    this.actions = const <Widget>[],
    this.subtitle,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      // Material and not Container, so the ripple of the links and buttons is seen on it
      child: Material(
        color: headerColor(context),
        child: Stack(
          children: <Widget>[
            ..._decorations(),
            SafeArea(
              bottom: false,
              // white icons and texts on the black background, also the IconButtons of the
              // actions (search, star, home...) that don't know they are in a header
              child: IconButtonTheme(
                data: IconButtonThemeData(
                    style: IconButton.styleFrom(foregroundColor: onHeaderColor)),
                child: IconTheme(
                  data: const IconThemeData(color: onHeaderColor),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        SizedBox(
                          height: 64,
                          child: Row(
                            children: <Widget>[
                              const SizedBox(width: 4),
                              leading ?? const SizedBox(width: 12),
                              Expanded(
                                child: large
                                    ? const SizedBox.shrink()
                                    : DefaultTextStyle(
                                        style: text.titleLarge!.copyWith(color: onHeaderColor),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        child: title,
                                      ),
                              ),
                              ...actions,
                              const SizedBox(width: 4),
                            ],
                          ),
                        ),
                        if (large)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                DefaultTextStyle(
                                  style: text.displaySmall!.copyWith(color: onHeaderColor),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  child: title,
                                ),
                                if (subtitle != null)
                                  DefaultTextStyle(
                                    style: text.bodyLarge!.copyWith(color: onHeaderColor),
                                    child: subtitle!,
                                  ),
                              ],
                            ),
                          ),
                        if (bottom != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: bottom,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // the two circles of the prototype at the top right corner: a filled one and a ring.
  // Bigger in the large header. They are cut by the borders of the header
  List<Widget> _decorations() {
    const Color disc = Color(0xFF3B3B3B);
    const Color ring = Color(0xFF777777);
    final double ringSize = large ? 320 : 210;
    final double discSize = large ? 280 : 160;
    return <Widget>[
      Positioned(
        right: large ? -158 : -116,
        top: large ? -40 : -120,
        child: Container(
          width: ringSize,
          height: ringSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ring),
          ),
        ),
      ),
      Positioned(
        right: large ? -136 : -78,
        top: large ? -120 : -96,
        child: Container(
          width: discSize,
          height: discSize,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: disc),
        ),
      ),
    ];
  }
}

// Goes to the home screen (building), removing all the other screens
void goHome(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(
        builder: (BuildContext context) => const ScreenPartition(id: "building")),
    (Route<dynamic> route) => false,
  );
}

// Opens a partition of the breadcrumbs rebuilding the stack of screens: building and then each
// partition down to it, so the back arrow goes up one level each time, as when navigating by
// hand. path: from the building to the partition, e.g. ["building", "ground_floor"]
void openAreaPath(BuildContext context, List<String> path) {
  final NavigatorState navigator = Navigator.of(context);
  goHome(context);
  for (final String id in path.skip(1)) {
    navigator.push(
        MaterialPageRoute<void>(builder: (BuildContext context) => ScreenPartition(id: id)));
  }
}

// Home button of the header
class HomeButton extends StatelessWidget {
  const HomeButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.home),
      tooltip: tr(context, 'place.building'),
      onPressed: () => goHome(context),
    );
  }
}

// Reload button of the header: asks the server again for what the screen shows, to see the
// changes made by other users (the app doesn't ask periodically). While waiting, a small
// spinner instead of the icon, and disabled so it's not pressed twice
class ReloadButton extends StatefulWidget {
  final Future<void> Function() onReload;

  const ReloadButton({super.key, required this.onReload});

  @override
  State<ReloadButton> createState() => _ReloadButtonState();
}

class _ReloadButtonState extends State<ReloadButton> {
  bool _loading = false;

  Future<void> _reload() async {
    setState(() => _loading = true);
    try {
      // the server is local and answers in a few ms: the spinner is kept a moment, so it's
      // seen that the screen has been reloaded
      await Future.wait(<Future<void>>[
        widget.onReload(),
        Future<void>.delayed(const Duration(milliseconds: 400)),
      ]);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: _loading
          ? SizedBox(
              width: 20,
              height: 20,
              // the color of the icons where it is: white in the header
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: IconTheme.of(context).color),
            )
          : const Icon(Icons.refresh),
      tooltip: tr(context, 'reload'),
      onPressed: _loading ? null : _reload,
    );
  }
}

// "🏠 Building › Ground floor › Room 1": where the current area is. The areas above it are
// links (underlined), the current one is not. The path is asked once to AreaPaths; meanwhile
// only the building and the current area are shown
class Breadcrumbs extends StatefulWidget {
  final String areaId;

  const Breadcrumbs({super.key, required this.areaId});

  @override
  State<Breadcrumbs> createState() => _BreadcrumbsState();
}

class _BreadcrumbsState extends State<Breadcrumbs> {
  late final Future<List<String>> _path;

  @override
  void initState() {
    super.initState();
    _path = AreaPaths.instance.pathTo(widget.areaId);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final TextStyle linkStyle = text.bodyMedium!.copyWith(
        color: onHeaderColor,
        decoration: TextDecoration.underline,
        decorationColor: onHeaderColor);
    final TextStyle currentStyle = text.labelLarge!.copyWith(color: onHeaderColor);
    return FutureBuilder<List<String>>(
      future: _path,
      builder: (BuildContext context, AsyncSnapshot<List<String>> snapshot) {
        final List<String> path = snapshot.data ??
            <String>[if (widget.areaId != "building") "building", widget.areaId];
        return Wrap(
          spacing: 6,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            const Icon(Icons.home, size: 18, color: onHeaderColor),
            for (int i = 0; i < path.length; i++) ...<Widget>[
              if (i > 0) Text('›', style: text.bodyMedium!.copyWith(color: onHeaderColor)),
              if (i == path.length - 1)
                PlaceName(nameArea, path[i], style: currentStyle)
              else
                InkWell(
                  onTap: () => openAreaPath(context, path.sublist(0, i + 1)),
                  child: PlaceName(nameArea, path[i], style: linkStyle),
                ),
            ],
          ],
        );
      },
    );
  }
}
