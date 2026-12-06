import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/router/app_router.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/widgets/app_sheet.dart';
import 'package:anilord/features/auth/domain/app_user.dart';
import 'package:anilord/features/auth/domain/auth_failure.dart';
import 'package:anilord/features/auth/presentation/auth_controller.dart';
import 'package:anilord/features/auth/presentation/auth_failure_text.dart';
import 'package:anilord/features/auth/presentation/auth_validators.dart';
import 'package:anilord/features/auth/presentation/widgets/auth_text_field.dart';

/// The verification screen: the address, a 60-second resend countdown, the
/// mail app, a silent check every four seconds, a new address and sign-out.
/// The router keeps the app unreachable until the address is verified.
class EmailVerificationScreen extends ConsumerStatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  ConsumerState<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends ConsumerState<EmailVerificationScreen> {
  static const int _resendSeconds = 60;
  static const Duration _autoCheckEvery = Duration(seconds: 4);

  Timer? _countdown;
  Timer? _autoCheck;
  int _secondsLeft = 0;
  bool _busy = false;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    _autoCheck = Timer.periodic(_autoCheckEvery, (_) => _check(quiet: true));
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _autoCheck?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _countdown?.cancel();
    setState(() => _secondsLeft = _resendSeconds);
    _countdown = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) return;
      setState(() => _secondsLeft = _secondsLeft - 1);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  Future<void> _resend() async {
    if (_busy || _secondsLeft > 0) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(authControllerProvider.notifier).sendEmailVerification();
      if (!mounted) return;
      setState(() => _sent = true);
      showAuthMessage(context, l10n.emailVerificationSent);
      _startCountdown();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      showAuthMessage(context, authFailureMessage(l10n, failure));
    } on Object {
      if (mounted) showAuthMessage(context, l10n.authErrorUnknown);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check({bool quiet = false}) async {
    if (_busy) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (!quiet) setState(() => _busy = true);
    try {
      final bool verified =
          await ref.read(authControllerProvider.notifier).refreshEmailVerified();
      if (!mounted) return;
      if (verified) {
        _autoCheck?.cancel();
        context.go(AppRoutes.latest);
      } else if (!quiet) {
        showAuthMessage(context, l10n.emailVerificationWaiting);
      }
    } finally {
      if (mounted && !quiet) setState(() => _busy = false);
    }
  }

  Future<void> _openMail() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      final bool opened = await launchUrl(
        Uri(scheme: 'mailto'),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        showAuthMessage(context, l10n.authErrorUnknown);
      }
    } catch (_) {
      if (mounted) showAuthMessage(context, l10n.authErrorUnknown);
    }
  }

  Future<void> _changeEmail() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? email = await AppSheets.raw<String>(
      context,
      builder: (BuildContext context) => _NewEmailSheet(l10n: l10n),
    );
    if (email == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .verifyBeforeUpdateEmail(email);
      if (!mounted) return;
      showAuthMessage(context, l10n.emailVerificationChangeSent);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      showAuthMessage(context, authFailureMessage(l10n, failure));
    } on Object {
      if (mounted) showAuthMessage(context, l10n.authErrorUnknown);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    await ref.read(authControllerProvider.notifier).signOut();
    if (mounted) context.go(AppRoutes.signIn);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppUser? user = ref.watch(authControllerProvider).asData?.value;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: AppSpacing.xxl),
              Icon(
                PhosphorIconsRegular.envelopeSimple,
                size: 64,
                color: scheme.primary,
              ).animate().fadeIn(duration: AppDurations.slow),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.emailVerificationTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.emailVerificationBody(user?.email ?? ''),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              if (_sent)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: AppSpacing.sm,
                  ),
                  child: Text(
                    l10n.emailVerificationSent,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: _busy ? null : _openMail,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.pillShape,
                  ),
                  textStyle: theme.textTheme.labelLarge,
                ),
                child: Text(l10n.emailVerificationOpenMail),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                onPressed: _busy ? null : _check,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.pillShape,
                  ),
                  textStyle: theme.textTheme.labelLarge,
                ),
                child: Text(
                  _busy
                      ? l10n.emailVerificationWaiting
                      : l10n.emailVerificationCheckNow,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: _busy || _secondsLeft > 0 ? null : _resend,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  textStyle: theme.textTheme.labelMedium,
                ),
                child: Text(
                  _secondsLeft > 0
                      ? l10n.emailVerificationResendIn(_secondsLeft)
                      : l10n.emailVerificationResend,
                ),
              ),
              TextButton(
                onPressed: _busy ? null : _changeEmail,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  textStyle: theme.textTheme.labelMedium,
                ),
                child: Text(l10n.emailVerificationChangeEmail),
              ),
              const SizedBox(height: AppSpacing.xl),
              TextButton(
                onPressed: _busy ? null : _signOut,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  foregroundColor: scheme.onSurfaceVariant,
                  textStyle: theme.textTheme.labelMedium,
                ),
                child: Text(l10n.signOutAction),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks for the replacement address before Firebase's verify-before-update
/// flow sends its link.
class _NewEmailSheet extends StatefulWidget {
  const _NewEmailSheet({required this.l10n});

  final AppLocalizations l10n;

  @override
  State<_NewEmailSheet> createState() => _NewEmailSheetState();
}

class _NewEmailSheetState extends State<_NewEmailSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    final FormState? form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    Navigator.of(context).pop(_email.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = widget.l10n;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.emailChangeTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            AuthTextField(
              controller: _email,
              label: l10n.emailVerificationNewEmail,
              icon: PhosphorIconsRegular.envelopeSimple,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const <String>[AutofillHints.email],
              validator: (String? value) => validateEmail(l10n, value),
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadii.pillShape,
                ),
                textStyle: theme.textTheme.labelLarge,
              ),
              child: Text(l10n.sendAction),
            ),
          ],
        ),
      ),
    );
  }
}
