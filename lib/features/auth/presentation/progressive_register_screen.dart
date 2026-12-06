import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/constants/countries.dart';
import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/router/app_router.dart';
import 'package:anilord/core/system/connectivity_status.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/widgets/app_avatar.dart';
import 'package:anilord/core/widgets/app_sheet.dart';
import 'package:anilord/features/auth/domain/account_state.dart';
import 'package:anilord/features/auth/domain/app_user.dart';
import 'package:anilord/features/auth/domain/auth_failure.dart';
import 'package:anilord/features/auth/presentation/auth_controller.dart';
import 'package:anilord/features/auth/presentation/auth_failure_text.dart';
import 'package:anilord/features/auth/presentation/auth_validators.dart';
import 'package:anilord/features/auth/presentation/username_rules.dart';
import 'package:anilord/features/auth/presentation/widgets/auth_buttons.dart';
import 'package:anilord/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:anilord/features/auth/presentation/widgets/auth_text_field.dart';
import 'package:anilord/features/auth/presentation/widgets/country_picker.dart';
import 'package:anilord/features/auth/presentation/widgets/profile_photo.dart';
import 'package:anilord/features/auth/presentation/widgets/username_field.dart';

/// The progressive registration and completion screen.
///
/// Email → password → confirm (the account is created here, quietly sending
/// the verification email) → display name → handle → photo → birth date →
/// country. Only the current step is active; finished ones collapse into
/// compact rows that can be tapped again.
class ProgressiveRegisterScreen extends ConsumerStatefulWidget {
  const ProgressiveRegisterScreen({
    super.key,
    this.resumeMode = false,
    this.googleMode = false,
    this.inSheet = false,
    this.onCompleted,
  });

  final bool resumeMode;
  final bool googleMode;

  /// Shown inside the non-dismissible completion sheet.
  final bool inSheet;

  /// Called instead of navigating when the profile is saved.
  final VoidCallback? onCompleted;

  @override
  ConsumerState<ProgressiveRegisterScreen> createState() =>
      _ProgressiveRegisterScreenState();
}

class _ProgressiveRegisterScreenState
    extends ConsumerState<ProgressiveRegisterScreen> {
  static const int _stepCount = 8;
  static const int _emailStep = 0;
  static const int _passwordStep = 1;
  static const int _confirmStep = 2;
  static const int _nameStep = 3;
  static const int _usernameStep = 4;
  static const int _photoStep = 5;
  static const int _birthStep = 6;
  static const int _countryStep = 7;

  int _step = 0;
  bool _busy = false;
  bool _obscure = true;
  bool _googleMode = false;
  bool _accountCreated = false;

  String _email = '';
  String _password = '';
  String _displayName = '';
  String _username = '';
  String? _avatarDataUrl;
  String? _remoteAvatarUrl;
  int? _birthYear;
  int? _birthMonth;
  int? _birthDay;
  String? _countryCode;

  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _usernameCtrl = TextEditingController();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _usernameFocus = FocusNode();
  final GlobalKey _activeKey = GlobalKey();
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _googleMode = widget.googleMode;
    final AppUser? user = ref.read(authControllerProvider).asData?.value;
    final bool signedIn = user != null && !user.isGuest;
    if (signedIn) {
      _email = user.email ?? '';
      _emailCtrl.text = _email;
      _displayName = user.displayName;
      _nameCtrl.text = _displayName;
      _username = user.username ?? '';
      _usernameCtrl.text = _username;
      _avatarDataUrl = user.avatarUrl;
      if (user.avatarUrl != null && user.avatarUrl!.startsWith('http')) {
        _remoteAvatarUrl = user.avatarUrl;
      }
      _countryCode = user.countryCode;
      _accountCreated = true;
      if (user.providers.contains('google')) _googleMode = true;
      _step = _firstMissingStep(user);
    } else {
      _step = _googleMode ? _nameStep : _emailStep;
    }
  }

  /// The first step the account is missing: the flow resumes there instead
  /// of restarting at the password.
  int _firstMissingStep(AppUser user) {
    int start = _nameStep;
    if (user.displayName.trim().length >= 2) start = _usernameStep;
    if ((user.username ?? '').isNotEmpty) start = _photoStep;
    if (user.avatarUrl != null || user.age != null) start = _birthStep;
    if (user.age != null) start = _countryStep;
    if (user.age != null && user.countryCode != null) return _stepCount;
    return start;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _nameFocus.dispose();
    _usernameFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    showAuthMessage(context, message);
  }

  bool get _hasEntries =>
      _emailCtrl.text.isNotEmpty ||
      _passwordCtrl.text.isNotEmpty ||
      _nameCtrl.text.isNotEmpty ||
      _usernameCtrl.text.isNotEmpty ||
      _avatarDataUrl != null ||
      _birthYear != null ||
      _countryCode != null;

  void _scrollToActive() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BuildContext? active = _activeKey.currentContext;
      if (active == null) return;
      Scrollable.ensureVisible(
        active,
        duration: AppDurations.normal,
        curve: AppCurves.standard,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  void _goTo(int step) {
    setState(() => _step = step);
    _scrollToActive();
  }

  Future<void> _advance() async {
    if (_busy) return;
    final AppLocalizations l10n = AppLocalizations.of(context);

    switch (_step) {
      case _emailStep:
        final String? error = validateEmail(l10n, _emailCtrl.text);
        if (error != null) {
          _showError(error);
          return;
        }
        _email = _emailCtrl.text.trim();
        _goTo(_passwordStep);
      case _passwordStep:
        final String? error = _validateStrongPassword(l10n, _passwordCtrl.text);
        if (error != null) {
          _showError(error);
          return;
        }
        _goTo(_confirmStep);
      case _confirmStep:
        final String password = _passwordCtrl.text;
        final String? error = _validateStrongPassword(l10n, password);
        if (error != null) {
          _showError(error);
          return;
        }
        if (_confirmCtrl.text != password) {
          _showError(l10n.authPasswordMismatch);
          return;
        }
        _password = password;
        if (!_googleMode) {
          await _createAccount(l10n);
          return;
        }
        _goTo(_nameStep);
      case _nameStep:
        final String? error = validateDisplayName(l10n, _nameCtrl.text);
        if (error != null) {
          _showError(error);
          return;
        }
        _displayName = _nameCtrl.text.trim();
        _goTo(_usernameStep);
      case _usernameStep:
        if (_username.trim().isEmpty ||
            !isValidUsername(_username)) {
          _showError(l10n.authUsernameInvalid);
          return;
        }
        _goTo(_photoStep);
      case _photoStep:
        _goTo(_birthStep);
      case _birthStep:
        if (_birthYear == null) {
          _showError(l10n.birthDateChoose);
          return;
        }
        if (!isOldEnough(_computeAge())) {
          _showError(l10n.authErrorAgeRestricted);
          return;
        }
        _goTo(_countryStep);
      case _countryStep:
        if (_countryCode == null) {
          _showError(l10n.labelCountry);
          return;
        }
        await _commitProfile(l10n);
    }
  }

  String? _validateStrongPassword(AppLocalizations l10n, String password) {
    final bool valid = password.length >= 8 &&
        RegExp('[A-Za-z]').hasMatch(password) &&
        RegExp('[0-9]').hasMatch(password) &&
        RegExp('[^A-Za-z0-9]').hasMatch(password);
    return valid ? null : l10n.authPasswordTooShort;
  }

  Future<void> _createAccount(AppLocalizations l10n) async {
    setState(() => _busy = true);
    try {
      await ref.read(authControllerProvider.notifier).registerWithEmail(
            email: _email,
            password: _password,
          );
      _accountCreated = true;
      // The verification email is sent in the background; the flow goes on.
      unawaited(() async {
        try {
          await ref
              .read(authControllerProvider.notifier)
              .sendEmailVerification();
        } catch (_) {}
      }());
      if (!mounted) return;
      _goTo(_nameStep);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      _showError(authFailureMessage(l10n, failure));
      if (failure is AuthEmailInUseFailure) _goTo(_emailStep);
    } catch (_) {
      _showError(l10n.authErrorUnknown);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _commitProfile(AppLocalizations l10n) async {
    setState(() => _busy = true);
    final DateTime? birthDate = _birthDate();
    try {
      await ref.read(authControllerProvider.notifier).updateProfile(
            displayName: _displayName,
            username: _username,
            avatarUrl: _avatarDataUrl,
          );
      await ref.read(authControllerProvider.notifier).updateDetails(
            age: _computeAge(),
            birthDate: birthDate,
            countryCode: _countryCode,
            profileComplete: true,
          );
      if (!mounted) return;
      if (widget.onCompleted != null) {
        widget.onCompleted!.call();
      } else if (_googleMode) {
        context.go(AppRoutes.latest);
      } else {
        context.go(AppRoutes.verifyEmail);
      }
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      _showError(authFailureMessage(l10n, failure));
      if (failure is AuthUsernameTakenFailure ||
          failure is AuthUsernameCooldownFailure) {
        _goTo(_usernameStep);
      }
    } catch (_) {
      _showError(l10n.authErrorUnknown);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  DateTime? _birthDate() {
    if (_birthYear == null || _birthMonth == null || _birthDay == null) {
      return null;
    }
    return DateTime(_birthYear!, _birthMonth!, _birthDay!);
  }

  int _computeAge() {
    final DateTime? birthDate = _birthDate();
    if (birthDate == null) return 0;
    return ageFromBirthDate(birthDate);
  }

  Future<void> _pickPhoto() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      final String? dataUrl = await pickProfilePhoto(context, l10n: l10n);
      if (dataUrl == null || !mounted) return;
      setState(() {
        _avatarDataUrl = dataUrl;
        _remoteAvatarUrl = null;
      });
    } on PhotoTooLargeException {
      _showError(l10n.photoTooLarge);
    } on Object {
      if (mounted) _showError(l10n.avatarPickFailed);
    }
  }

  Future<void> _pickBirthDate() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DateTime now = DateTime.now();
    final List<int>? result = await AppSheets.raw<List<int>>(
      context,
      builder: (BuildContext context) => _BirthDateSheet(
        year: _birthYear ?? (now.year - 20),
        month: _birthMonth ?? 1,
        day: _birthDay ?? 1,
        title: l10n.birthDateChoose,
        action: l10n.saveChanges,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _birthYear = result[0];
      _birthMonth = result[1];
      _birthDay = result[2];
    });
  }

  Future<void> _pickCountry() async {
    final AppCountry? country =
        await pickCountry(context, current: _countryCode);
    if (country == null || !mounted) return;
    setState(() => _countryCode = country.code);
  }

  Future<void> _signOut() async {
    await ref.read(authControllerProvider.notifier).signOut();
    if (!mounted) return;
    if (widget.inSheet) {
      Navigator.of(context).pop();
    } else {
      context.go(AppRoutes.signIn);
    }
  }

  /// Leaves the screen: a half-finished registration asks first.
  Future<void> _leave() async {
    if (widget.inSheet) {
      // The only exit inside the sheet is the small sign-out action.
      return;
    }
    if (!_accountCreated && !_hasEntries) {
      _goBackDestination();
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? leave = await AppSheets.dialog<bool>(
      context,
      title: l10n.registerDiscardTitle,
      message: l10n.registerDiscardBody,
      secondaryLabel: l10n.cancel,
      secondaryValue: false,
      primaryLabel: l10n.discardAction,
      primaryValue: true,
      destructive: true,
    );
    if (leave != true || !mounted) return;
    _goBackDestination();
  }

  void _goBackDestination() {
    final AccountState state =
        accountStateOf(ref.read(authControllerProvider).asData?.value);
    switch (state) {
      case AccountState.complete:
        context.go(AppRoutes.latest);
      case AccountState.authenticatedUnverified:
        context.go(AppRoutes.verifyEmail);
      case AccountState.verifiedProfileIncomplete:
        context.go(AppRoutes.complete);
      case AccountState.guest:
        context.go(AppRoutes.latest);
      case AccountState.signedOut:
        context.go(AppRoutes.signIn);
    }
  }

  void _back() {
    final int floor = _googleMode && !_accountCreated ? _nameStep : _nameStep;
    if (_step > floor) {
      _goTo(_step - 1);
      return;
    }
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool offline = ref.watch(offlineProvider);

    final List<Widget> content = <Widget>[
      if (widget.inSheet)
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: _busy ? null : _signOut,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
              ),
              textStyle: theme.textTheme.labelSmall,
            ),
            child: Text(l10n.signOutAction),
          ),
        )
      else
        const SizedBox(height: AppSpacing.md),
      ClipRRect(
        borderRadius: AppRadii.pillShape,
        child: LinearProgressIndicator(
          value: _step / _stepCount,
          minHeight: 3,
          backgroundColor: scheme.surfaceContainerHighest,
          valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      Text(
        _accountCreated
            ? l10n.completeProfileTitle
            : l10n.registerTitle,
        style: theme.textTheme.headlineMedium,
      ),
      if (offline && !_accountCreated)
        Padding(
          padding: const EdgeInsetsDirectional.only(top: AppSpacing.xs),
          child: Text(
            l10n.authOfflineNotice,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      const SizedBox(height: AppSpacing.lg),
      ..._completedRows(theme, scheme, l10n),
      KeyedSubtree(
        key: _activeKey,
        child: AnimatedSwitcher(
          duration: AppDurations.normal,
          switchInCurve: AppCurves.standard,
          switchOutCurve: AppCurves.standard,
          transitionBuilder: (Widget child, Animation<double> animation) {
            return FadeTransition(
              opacity: animation,
              child: SizeTransition(
                sizeFactor: animation,
                alignment: AlignmentDirectional.topCenter,
                child: child,
              ),
            );
          },
          child: KeyedSubtree(
            key: ValueKey<int>(_step),
            child: _activeStep(theme, scheme, l10n),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.xl),
      AuthPrimaryButton(
        label: _step == _countryStep ? l10n.registerAction : l10n.authNext,
        loading: _busy,
        onPressed: _busy || (offline && !_accountCreated) ? null : _advance,
      ),
      const SizedBox(height: AppSpacing.lg),
    ];

    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: content,
    );

    if (widget.inSheet) {
      return PopScope(
        canPop: false,
        child: SingleChildScrollView(
          controller: _scroll,
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: AutofillGroup(child: body),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) _leave();
      },
      child: AuthScaffold(
        showBack: true,
        onBack: _back,
        children: <Widget>[AutofillGroup(child: body)],
      ),
    );
  }

  List<Widget> _completedRows(
    ThemeData theme,
    ColorScheme scheme,
    AppLocalizations l10n,
  ) {
    final List<Widget> rows = <Widget>[];
    if (_step > _emailStep && !_googleMode) {
      rows.add(_row(theme, scheme, l10n.labelEmail, _email,
          () => _goTo(_emailStep)));
    }
    if (_step > _passwordStep && !_googleMode) {
      rows.add(_row(theme, scheme, l10n.labelPassword, '••••••••',
          () => _goTo(_passwordStep)));
    }
    if (_step > _nameStep) {
      rows.add(_row(theme, scheme, l10n.labelDisplayName, _displayName,
          () => _goTo(_nameStep)));
    }
    if (_step > _usernameStep) {
      rows.add(_row(theme, scheme, l10n.labelUsername, '@$_username',
          () => _goTo(_usernameStep)));
    }
    if (_step > _photoStep) {
      rows.add(_row(
        theme,
        scheme,
        l10n.photoLabel,
        _avatarDataUrl == null && _remoteAvatarUrl != null
            ? '✓'
            : l10n.photoLabel,
        () => _goTo(_photoStep),
        trailing: _avatarDataUrl == null && _remoteAvatarUrl == null
            ? l10n.skipAction
            : null,
      ));
    }
    if (_step > _birthStep) {
      rows.add(_row(theme, scheme, l10n.ageLabel, '$_birthDay/$_birthMonth/$_birthYear',
          () => _goTo(_birthStep)));
    }
    if (rows.isNotEmpty) rows.add(const SizedBox(height: AppSpacing.sm));
    return rows;
  }

  Widget _row(
    ThemeData theme,
    ColorScheme scheme,
    String label,
    String value,
    VoidCallback onTap, {
    String? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.largeShape,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: <Widget>[
            Icon(
              PhosphorIconsRegular.checkCircle,
              size: 16,
              color: scheme.primary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const Spacer(),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            if (trailing != null)
              Text(
                trailing,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            Icon(
              PhosphorIconsRegular.pencilSimple,
              size: 14,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _activeStep(
    ThemeData theme,
    ColorScheme scheme,
    AppLocalizations l10n,
  ) {
    switch (_step) {
      case _emailStep:
        return AuthTextField(
          controller: _emailCtrl,
          focusNode: _emailFocus,
          label: l10n.labelEmail,
          icon: PhosphorIconsRegular.envelopeSimple,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const <String>[AutofillHints.email],
          enabled: !_busy,
          nextFocus: _passwordFocus,
          validator: (String? value) => validateEmail(l10n, value),
          onChanged: (_) => setState(() {}),
        );
      case _passwordStep:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AuthTextField(
              controller: _passwordCtrl,
              focusNode: _passwordFocus,
              label: l10n.labelPassword,
              icon: PhosphorIconsRegular.lockSimple,
              obscureText: _obscure,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.newPassword],
              enabled: !_busy,
              nextFocus: _confirmFocus,
              visibilityLabel: l10n.passwordVisibility,
              onToggleVisibility: () => setState(() => _obscure = !_obscure),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.sm),
            _passwordChecklist(theme, scheme, l10n, _passwordCtrl.text),
          ],
        );
      case _confirmStep:
        return AuthTextField(
          controller: _confirmCtrl,
          focusNode: _confirmFocus,
          label: l10n.labelConfirmPassword,
          icon: PhosphorIconsRegular.lockSimple,
          obscureText: _obscure,
          textInputAction: TextInputAction.done,
          enabled: !_busy,
          visibilityLabel: l10n.passwordVisibility,
          onToggleVisibility: () => setState(() => _obscure = !_obscure),
          onFieldSubmitted: (_) => _advance(),
          onChanged: (_) => setState(() {}),
        );
      case _nameStep:
        return AuthTextField(
          controller: _nameCtrl,
          focusNode: _nameFocus,
          label: l10n.labelDisplayName,
          icon: PhosphorIconsRegular.user,
          textInputAction: TextInputAction.next,
          autofillHints: const <String>[AutofillHints.name],
          enabled: !_busy,
          nextFocus: _usernameFocus,
          validator: (String? value) => validateDisplayName(l10n, value),
          onChanged: (_) => setState(() {}),
        );
      case _usernameStep:
        return UsernameField(
          controller: _usernameCtrl,
          focusNode: _usernameFocus,
          initialUsername: _username,
          enabled: !_busy,
          label: l10n.labelUsername,
          onStatusChanged: (String available) {
            if (available != _username) setState(() => _username = available);
          },
        );
      case _photoStep:
        final String? preview = _avatarDataUrl ?? _remoteAvatarUrl;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(child: AppAvatar(avatarUrl: preview, size: 96)),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickPhoto,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadii.pillShape,
                ),
              ),
              icon: const Icon(PhosphorIconsRegular.imageSquare, size: 18),
              label: Text(l10n.photoChooseOptional),
            ),
            TextButton(
              onPressed: _busy ? null : () => _advance(),
              child: Text(l10n.skipAction),
            ),
          ],
        );
      case _birthStep:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            OutlinedButton(
              onPressed: _busy ? null : _pickBirthDate,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadii.pillShape,
                ),
              ),
              child: Text(
                _birthYear == null
                    ? l10n.birthDateChoose
                    : '$_birthDay/$_birthMonth/$_birthYear',
              ),
            ),
            if (_birthYear != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  l10n.ageYears(_computeAge()),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        );
      case _countryStep:
      default:
        final AppCountry? country = countryByCode(_countryCode);
        final bool arabic =
            Localizations.localeOf(context).languageCode == 'ar';
        return OutlinedButton(
          onPressed: _busy ? null : _pickCountry,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 48),
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadii.pillShape,
            ),
          ),
          child: Text(
            country == null
                ? l10n.labelCountry
                : '${country.flag}  ${country.name(arabic)}',
          ),
        );
    }
  }

  Widget _passwordChecklist(
    ThemeData theme,
    ColorScheme scheme,
    AppLocalizations l10n,
    String password,
  ) {
    final List<MapEntry<String, bool>> items = <MapEntry<String, bool>>[
      MapEntry<String, bool>(l10n.passwordRuleLength, password.length >= 8),
      MapEntry<String, bool>(
        l10n.passwordRuleLetter,
        RegExp('[A-Za-z]').hasMatch(password),
      ),
      MapEntry<String, bool>(
        l10n.passwordRuleNumber,
        RegExp('[0-9]').hasMatch(password),
      ),
      MapEntry<String, bool>(
        l10n.passwordRuleSymbol,
        RegExp('[^A-Za-z0-9]').hasMatch(password),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final MapEntry<String, bool> item in items)
          Row(
            children: <Widget>[
              Icon(
                item.value
                    ? PhosphorIconsFill.check
                    : PhosphorIconsRegular.circle,
                size: 14,
                color: item.value ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Text(
                item.key,
                style: theme.textTheme.bodySmall?.copyWith(
                  color:
                      item.value ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// The birth date wheel: year, month, day, in the app's own sheet.
class _BirthDateSheet extends StatefulWidget {
  const _BirthDateSheet({
    required this.year,
    required this.month,
    required this.day,
    required this.title,
    required this.action,
  });

  final int year;
  final int month;
  final int day;
  final String title;
  final String action;

  @override
  State<_BirthDateSheet> createState() => _BirthDateSheetState();
}

class _BirthDateSheetState extends State<_BirthDateSheet> {
  late int _year = widget.year;
  late int _month = widget.month;
  late int _day = widget.day;

  List<int> _daysInMonth(int year, int month) {
    final int count = DateUtils.getDaysInMonth(year, month);
    return <int>[for (int day = 1; day <= count; day++) day];
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final int currentYear = DateTime.now().year;
    final List<int> days = _daysInMonth(_year, _month);
    final int safeDay = _day.clamp(1, days.length);

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.3),
                borderRadius: AppRadii.pillShape,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            widget.title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 180,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: ListWheelScrollView.useDelegate(
                    itemExtent: 40,
                    controller: FixedExtentScrollController(
                      initialItem: _year - (currentYear - 100),
                    ),
                    onSelectedItemChanged: (int index) {
                      setState(() {
                        _year = currentYear - 100 + index;
                        _day = _day.clamp(
                          1,
                          _daysInMonth(_year, _month).length,
                        );
                      });
                    },
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: 101,
                      builder: (BuildContext context, int index) => Center(
                        child: Text(
                          '${currentYear - 100 + index}',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListWheelScrollView.useDelegate(
                    itemExtent: 40,
                    controller: FixedExtentScrollController(
                      initialItem: _month - 1,
                    ),
                    onSelectedItemChanged: (int index) {
                      setState(() {
                        _month = index + 1;
                        _day = _day.clamp(
                          1,
                          _daysInMonth(_year, _month).length,
                        );
                      });
                    },
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: 12,
                      builder: (BuildContext context, int index) => Center(
                        child: Text(
                          '${index + 1}',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListWheelScrollView.useDelegate(
                    itemExtent: 40,
                    controller: FixedExtentScrollController(
                      initialItem: safeDay - 1,
                    ),
                    onSelectedItemChanged: (int index) =>
                        setState(() => _day = index + 1),
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: days.length,
                      builder: (BuildContext context, int index) => Center(
                        child: Text(
                          '${days[index]}',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: () => Navigator.of(context)
                .pop(<int>[_year, _month, safeDay]),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 48),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadii.pillShape,
              ),
              textStyle: theme.textTheme.labelLarge,
            ),
            child: Text(widget.action),
          ),
        ],
      ),
    );
  }
}
