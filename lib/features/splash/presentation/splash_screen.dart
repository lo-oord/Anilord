import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:anilord/core/router/app_router.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/features/auth/domain/app_user.dart';
import 'package:anilord/features/auth/presentation/auth_controller.dart';
import 'package:anilord/features/library/data/library_providers.dart';
import 'package:anilord/features/notifications/domain/notification_target.dart';

/// Continues the native splash: the same logo, at its native size, in the same
/// centred position on the same background, now fading in with a whisper of
/// scale while the app finishes initialising.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  static const Duration _minimumDisplay = Duration(milliseconds: 1600);
  static const Duration _entrance = Duration(milliseconds: 800);

  bool _visible = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    // Let the first frame paint the logo at its native size before the fade
    // starts, so the handoff from the native splash has no jump.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    setState(() => _visible = true);

    final Future<void> ready = Future.wait<void>(
      <Future<void>>[
        ref
            .read(authControllerProvider.future)
            .then<void>((_) {}, onError: (Object _) {}),
        openLibraryStorage(),
      ],
    );
    await Future.wait<void>(<Future<void>>[
      Future<void>.delayed(_minimumDisplay),
      ready,
    ]);
    if (!mounted) return;
    setState(() => _leaving = true);
    await Future<void>.delayed(AppDurations.normal);
    if (!mounted) return;

    // A notification that launched the app decides where it lands.
    final NotificationTarget? target = notificationIntent.value;
    if (target != null) {
      notificationIntent.value = null;
      context.go(target.path);
      return;
    }

    final AppUser? user = ref.read(authControllerProvider).asData?.value;
    context.go(user == null ? AppRoutes.signIn : AppRoutes.latest);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      body: AnimatedOpacity(
        opacity: _leaving ? 0 : (_visible ? 1 : 0),
        duration: _leaving ? AppDurations.normal : _entrance,
        curve: AppCurves.standard,
        child: Center(
          child: AnimatedScale(
            scale: _visible ? 1 : 0.96,
            duration: _entrance,
            curve: AppCurves.standard,
            child: Image.asset(
              'assets/branding/splash.png',
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
      ),
    );
  }
}
