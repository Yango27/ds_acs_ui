import 'package:acs_ui/state/favorites.dart';
import 'package:acs_ui/widgets/favorites_widgets.dart';
import 'package:acs_ui/settings/l10n.dart';
import 'package:acs_ui/state/recent_areas.dart';
import 'package:acs_ui/screens/screen_favorites.dart';
import 'package:acs_ui/screens/screen_users.dart';
import 'package:acs_ui/state/sim_time.dart';
import 'package:acs_ui/settings/theme_settings.dart';
import 'package:acs_ui/state/users.dart';
import 'package:material_ui/material_ui.dart';

// Side menu of the app, only in the home screen (building), opened with the menu button of
// the header. At the top, Favorites (opens their own screen, so many favorites don't fill the
// drawer). There is no item for the building: the drawer is only in its screen. Below, each
// part in its own card, and the cards that go together under a title:
//   - Recent: the last areas and doors used
//   - SIMULATION: the current user (and a button to change it) and the real or simulated time,
//     the two things that decide what is allowed
//   - SETTINGS: language and light / dark mode
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 20, 16, 12),
              child: Text('ACS · ${tr(context, 'app.subtitle')}',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(color: colors.onSurfaceVariant)),
            ),
            ListenableBuilder(
              listenable: Favorites.instance,
              builder: (BuildContext context, Widget? child) => _navItem(
                context,
                icon: Icons.star_border,
                label: tr(context, 'fav.title'),
                trailing: '${Favorites.instance.all.length}',
                onTap: () {
                  final NavigatorState navigator = Navigator.of(context);
                  navigator.pop(); // close the drawer before opening the screen
                  navigator.push(MaterialPageRoute<void>(
                      builder: (BuildContext context) => const ScreenFavorites()));
                },
              ),
            ),
            const SizedBox(height: 8),
            // each part of the drawer in its own card, and the cards that go together under a
            // title, so it's clear that e.g. the recent list and the user have nothing to do
            _card(
              context,
              icon: Icons.history,
              title: tr(context, 'recent.title'),
              padded: false, // the tiles already have their margins
              child: ListenableBuilder(
                listenable: RecentAreas.instance,
                builder: (BuildContext context, Widget? child) {
                  final List<Favorite> recent = RecentAreas.instance.items;
                  if (recent.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Text(tr(context, 'recent.empty'),
                          style: Theme.of(context).textTheme.bodyMedium),
                    );
                  }
                  // state, star to make it favorite and navigation.
                  // building is never recorded, so the current screen is never in the list
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (final Favorite item in recent)
                        FavoriteTile(item,
                            inDrawer: true, key: ValueKey('recent/${item.kind}/${item.id}')),
                    ],
                  );
                },
              ),
            ),
            // the user and the time decide what is allowed, that's why they go together
            _groupTitle(context, tr(context, 'drawer.simulation'),
                hint: tr(context, 'drawer.simulation_hint')),
            _card(context,
                icon: Icons.person_outline,
                title: tr(context, 'users.current'),
                child: _userHeader(context)),
            _card(context,
                icon: Icons.schedule, title: tr(context, 'time.title'), child: const TimeControl()),
            _groupTitle(context, tr(context, 'settings.title')),
            _card(context,
                icon: Icons.translate, title: tr(context, 'language'), child: _languageSelector()),
            _card(context,
                icon: Icons.contrast, title: tr(context, 'theme.title'), child: _themeSelector()),
          ],
        ),
      ),
    );
  }

  // item of the navigation, as in the prototype: a pill with icon, label and a number
  Widget _navItem(BuildContext context,
      {required IconData icon,
      required String label,
      required VoidCallback onTap,
      String? trailing}) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Icon(icon, color: colors.onSurface),
          title: Text(label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: colors.onSurface)),
          trailing: trailing == null
              ? null
              : Text(trailing,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: colors.onSurfaceVariant)),
          onTap: onTap,
        ),
      ),
    );
  }

  // current user and the button to change it, that opens ScreenUsers on top of the home screen,
  // so its back arrow goes back here without changing the user
  Widget _userHeader(BuildContext context) {
    final AppUser user = CurrentUser.instance.user;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            CircleAvatar(
              backgroundColor: user.group.color,
              foregroundColor: Colors.white,
              child: Text(user.name[0]),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(user.name, style: Theme.of(context).textTheme.titleMedium),
                  Text(tr(context, 'group.${user.group.key}'),
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.switch_account),
          label: Text(tr(context, 'users.change')),
          onPressed: () {
            final NavigatorState navigator = Navigator.of(context);
            navigator.pop(); // close the drawer before opening the screen
            navigator.push(MaterialPageRoute<void>(
                builder: (BuildContext context) => const ScreenUsers()));
          },
        ),
      ],
    );
  }

  // English, Spanish or Catalan
  Widget _languageSelector() {
    return ListenableBuilder(
      listenable: AppLanguage.instance,
      builder: (BuildContext context, Widget? child) => SegmentedButton<String>(
        showSelectedIcon: false,
        segments: <ButtonSegment<String>>[
          for (final MapEntry<String, String> language in appLanguages.entries)
            ButtonSegment<String>(value: language.key, label: Text(language.value)),
        ],
        selected: <String>{AppLanguage.instance.code},
        onSelectionChanged: (Set<String> selection) =>
            AppLanguage.instance.setLanguage(selection.first),
      ),
    );
  }

  // light (the default) or dark
  Widget _themeSelector() {
    return ListenableBuilder(
      listenable: ThemeSettings.instance,
      builder: (BuildContext context, Widget? child) => SegmentedButton<ThemeMode>(
        segments: <ButtonSegment<ThemeMode>>[
          ButtonSegment<ThemeMode>(
              value: ThemeMode.light,
              icon: const Icon(Icons.light_mode),
              label: Text(tr(context, 'theme.light'))),
          ButtonSegment<ThemeMode>(
              value: ThemeMode.dark,
              icon: const Icon(Icons.dark_mode),
              label: Text(tr(context, 'theme.dark'))),
        ],
        // without the check mark, like the language selector
        showSelectedIcon: false,
        selected: <ThemeMode>{ThemeSettings.instance.mode},
        onSelectionChanged: (Set<ThemeMode> selection) =>
            ThemeSettings.instance.setMode(selection.first),
      ),
    );
  }

  // A part of the drawer: white card with a grey border on the grey background of the drawer,
  // with its icon and title at the top. padded: false for content that has its own margins
  Widget _card(BuildContext context,
      {required IconData icon,
      required String title,
      required Widget child,
      bool padded = true}) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        // the same border as the cards of the screens (outline), stronger than outlineVariant
        border: Border.all(color: colors.outline),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency, // ripple of the recent tiles on the white card
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: colors.secondaryContainer,
                    foregroundColor: colors.onSecondaryContainer,
                    child: Icon(icon, size: 16),
                  ),
                  const SizedBox(width: 10),
                  Text(title,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(color: colors.onSurface)),
                ],
              ),
            ),
            padded
                ? Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: child)
                : child,
          ],
        ),
      ),
    );
  }

  // Title of a group of cards, in small capitals, with an optional explanation below
  Widget _groupTitle(BuildContext context, String text, {String? hint}) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 16, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(text.toUpperCase(),
              style: theme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant, letterSpacing: 1.2)),
          if (hint != null)
            Text(hint, style: theme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}
