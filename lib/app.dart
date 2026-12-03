import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/l10n/locale_controller.dart';
import 'package:anilord/core/router/app_router.dart';
import 'package:anilord/core/theme/app_theme.dart';
import 'package:anilord/core/theme/theme_controller.dart';
import 'package:anilord/core/widgets/system_ui_frame.dart';

class AnilordApp extends ConsumerWidget {
  const AnilordApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoRouter router = ref.watch(routerProvider);
    final Locale locale = ref.watch(localeControllerProvider);
    final AppThemeMode themeMode = ref.watch(themeControllerProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (BuildContext context) =>
          AppLocalizations.of(context).appName,
      theme: AppTheme.light,
      darkTheme: themeMode.isBlack ? AppTheme.black : AppTheme.dark,
      themeMode: themeMode.themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: router,
      builder: (BuildContext context, Widget? child) =>
          SystemUiFrame(child: child),
    );
  }
}
