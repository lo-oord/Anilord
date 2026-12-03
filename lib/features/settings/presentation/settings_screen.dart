import 'package:material_ui/material_ui.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/widgets/section_scaffold.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SectionScaffold(
      title: AppLocalizations.of(context).settingsTab,
    );
  }
}
