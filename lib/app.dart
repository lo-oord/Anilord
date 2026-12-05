import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/l10n/locale_controller.dart';
import 'package:anilord/core/sources/config/source_config_provider.dart';
import 'package:anilord/core/router/app_router.dart';
import 'package:anilord/core/settings/app_settings.dart';
import 'package:anilord/core/system/orientation_guard.dart';
import 'package:anilord/core/theme/app_theme.dart';
import 'package:anilord/core/theme/theme_controller.dart';
import 'package:anilord/core/updates/app_update.dart';
import 'package:anilord/core/utils/preferences.dart';
import 'package:anilord/core/widgets/app_scroll_behavior.dart';
import 'package:anilord/core/widgets/system_ui_frame.dart';
import 'package:anilord/features/downloads/data/download_providers.dart';
import 'package:anilord/features/library/data/library_providers.dart';
import 'package:anilord/features/library/domain/library_entry.dart';
import 'package:anilord/features/notifications/data/library_alert_index.dart';
import 'package:anilord/features/notifications/domain/notification_target.dart';

class AnilordApp extends ConsumerStatefulWidget {
  const AnilordApp({super.key});

  @override
  ConsumerState<AnilordApp> createState() => _AnilordAppState();
}

class _AnilordAppState extends ConsumerState<AnilordApp> {
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () => ref.read(sourceConfigProvider.notifier).refreshIfStale(),
  );

  @override
  void initState() {
    super.initState();
    notificationIntent.addListener(_openNotification);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openNotification();
      // Warms the downloader so interrupted episodes resume on start-up.
      ref.read(downloadServiceProvider);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    notificationIntent.removeListener(_openNotification);
    super.dispose();
  }

  /// A notification tapped while the app is running opens its own screen: the
  /// player for a library episode, the latest tab for the digest.
  void _openNotification() {
    final NotificationTarget? target = notificationIntent.value;
    if (target == null || !mounted) return;
    final GoRouter router = ref.read(routerProvider);
    // The splash decides where the entrance lands and reads the same target.
    if (router.state.uri.path == AppRoutes.splash) return;
    notificationIntent.value = null;
    router.push(target.path);
  }

  @override
  Widget build(BuildContext context) {
    final GoRouter router = ref.watch(routerProvider);
    final Locale locale = ref.watch(localeControllerProvider);
    final AppThemeMode themeMode = ref.watch(themeControllerProvider);
    final bool amoled = ref.watch(amoledModeProvider);
    final AppSettings settings = ref.watch(appSettingsProvider);

    ref.listen<AsyncValue<List<LibraryEntry>>>(libraryEntriesProvider, (
      AsyncValue<List<LibraryEntry>>? previous,
      AsyncValue<List<LibraryEntry>> next,
    ) {
      final List<LibraryEntry>? entries = next.asData?.value;
      if (entries == null) return;
      updateLibraryAlertIndex(ref.read(sharedPreferencesProvider), entries);
    });

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (BuildContext context) =>
          AppLocalizations.of(context).appName,
      theme: AppTheme.light,
      darkTheme: amoled ? AppTheme.black : AppTheme.dark,
      themeMode: themeMode.themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: router,
      scrollBehavior: const AppScrollBehavior(),
      builder: (BuildContext context, Widget? child) => SystemUiFrame(
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(settings.textScale.factor),
          ),
          child: OrientationGuard(
            router: router,
            child: AppUpdateGate(
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
