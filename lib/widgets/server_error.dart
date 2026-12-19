import 'package:acs_ui/data/requests.dart';
import 'package:acs_ui/settings/l10n.dart';
import 'package:acs_ui/state/names.dart';
import 'package:acs_ui/widgets/acs_header.dart';
import 'package:material_ui/material_ui.dart';

// Shown instead of a screen when its first request fails, usually because the server isn't
// running. The app doesn't ask periodically, so it has a button to try again. The header
// keeps the back and home buttons to leave the screen
class ServerErrorView extends StatelessWidget {
  final String areaId;
  final VoidCallback onRetry;

  const ServerErrorView({super.key, required this.areaId, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final bool canGoBack = Navigator.of(context).canPop();
    return Scaffold(
      body: Column(
        children: <Widget>[
          AcsHeader(
            leading: canGoBack ? const BackButton() : null,
            title: PlaceName(nameArea, areaId),
            actions: <Widget>[if (canGoBack) const HomeButton()],
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.cloud_off, size: 48, color: colors.onSurfaceVariant),
                    const SizedBox(height: 12),
                    Text(tr(context, 'server.unreachable'),
                        style: text.titleMedium, textAlign: TextAlign.center),
                    const SizedBox(height: 4),
                    Text(trf(context, 'server.unreachable.hint', <String, String>{'url': baseUrl}),
                        style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(tr(context, 'retry')),
                      onPressed: onRetry,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
