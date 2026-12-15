import 'package:acs_ui/settings/l10n.dart';
import 'package:material_ui/material_ui.dart';

// AppBar button to choose the language of the app. The current one has a check mark
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.translate),
      tooltip: tr(context, 'language'),
      onSelected: (String code) => AppLanguage.instance.setLanguage(code),
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        for (final MapEntry<String, String> language in appLanguages.entries)
          CheckedPopupMenuItem<String>(
            value: language.key,
            checked: language.key == AppLanguage.instance.code,
            child: Text(language.value),
          ),
      ],
    );
  }
}
