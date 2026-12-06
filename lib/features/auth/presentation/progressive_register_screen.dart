import 'dart:async';
import 'dart:convert';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/router/app_router.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/widgets/app_sheet.dart';
import 'package:anilord/features/auth/domain/app_user.dart';
import 'package:anilord/features/auth/domain/auth_failure.dart';
import 'package:anilord/features/auth/presentation/auth_controller.dart';
import 'package:anilord/features/auth/presentation/auth_failure_text.dart';
import 'package:anilord/features/auth/presentation/auth_validators.dart';
import 'package:anilord/features/auth/presentation/username_rules.dart';
import 'package:anilord/features/auth/presentation/widgets/auth_buttons.dart';
import 'package:anilord/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:anilord/features/auth/presentation/widgets/auth_text_field.dart';

class _Country {
  const _Country(this.code, this.flag, this.arabic, this.english);
  final String code;
  final String flag;
  final String arabic;
  final String english;
}

const List<_Country> _countries = <_Country>[
  _Country('SA', '🇸🇦', 'السعودية', 'Saudi Arabia'),
  _Country('AE', '🇦🇪', 'الإمارات', 'United Arab Emirates'),
  _Country('EG', '🇪🇬', 'مصر', 'Egypt'),
  _Country('KW', '🇰🇼', 'الكويت', 'Kuwait'),
  _Country('QA', '🇶🇦', 'قطر', 'Qatar'),
  _Country('BH', '🇧🇭', 'البحرين', 'Bahrain'),
  _Country('OM', '🇴🇲', 'عُمان', 'Oman'),
  _Country('JO', '🇯🇴', 'الأردن', 'Jordan'),
  _Country('LB', '🇱🇧', 'لبنان', 'Lebanon'),
  _Country('IQ', '🇮🇶', 'العراق', 'Iraq'),
  _Country('SY', '🇸🇾', 'سوريا', 'Syria'),
  _Country('PS', '🇵🇸', 'فلسطين', 'Palestine'),
  _Country('YE', '🇾🇪', 'اليمن', 'Yemen'),
  _Country('MA', '🇲🇦', 'المغرب', 'Morocco'),
  _Country('DZ', '🇩🇿', 'الجزائر', 'Algeria'),
  _Country('TN', '🇹🇳', 'تونس', 'Tunisia'),
  _Country('LY', '🇱🇾', 'ليبيا', 'Libya'),
  _Country('SD', '🇸🇩', 'السودان', 'Sudan'),
  _Country('OTHER', '🌍', 'دولة أخرى', 'Other'),
];

class ProgressiveRegisterScreen extends ConsumerStatefulWidget {
  const ProgressiveRegisterScreen({
    super.key,
    this.resumeMode = false,
    this.googleMode = false,
  });

  final bool resumeMode;
  final bool googleMode;

  @override
  ConsumerState<ProgressiveRegisterScreen> createState() =>
      _ProgressiveRegisterScreenState();
}

class _ProgressiveRegisterScreenState
    extends ConsumerState<ProgressiveRegisterScreen> {
  // Step index 0..6
  int _step = 0;
  bool _busy = false;
  bool _obscure = true;
  bool _googleMode = false;

  // Values
  String _email = '';
  String _password = '';
  String _displayName = '';
  String _username = '';
  String? _avatarDataUrl;
  int? _birthYear;
  int? _birthMonth;
  int? _birthDay;
  String? _countryCode;

  // controllers
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _usernameCtrl = TextEditingController();

  // username state
  Timer? _usernameTimer;
  bool _checkingUsername = false;
  bool? _usernameAvailable;
  String? _usernameReason;
  List<String> _suggestions = const <String>[];

  @override
  void initState() {
    super.initState();
    _googleMode = widget.googleMode;
    // Always resume from the signed-in account when one exists, so the screen
    // never restarts at the password step after account creation (which made
    // the password step repeat and hid the later fields).
    final AppUser? existingUser =
        ref.read(authControllerProvider).asData?.value;
    final bool hasSignedInUser =
        existingUser != null && !existingUser.isGuest;
    if (hasSignedInUser || widget.resumeMode || widget.googleMode) {
      final AppUser? user = existingUser;
      if (user != null) {
        _emailCtrl.text = user.email ?? '';
        _email = user.email ?? '';
        _displayName = user.displayName;
        _nameCtrl.text = user.displayName;
        _username = user.username ?? '';
        _usernameCtrl.text = user.username ?? '';
        _avatarDataUrl = user.avatarUrl;
        _countryCode = user.countryCode;
        if (user.providers.contains('google')) _googleMode = true;
        // Determine first missing step. For an email account the password was
        // already provided during registration, so we never restart at step 1.
        int start = _googleMode ? 2 : 0;
        if (!_googleMode) {
          if (_email.trim().isNotEmpty) start = 2;
        }
        if (_displayName.trim().isNotEmpty) start = 3;
        if (_username.trim().isNotEmpty) start = 4;
        if (_avatarDataUrl != null) start = 5;
        if (user.age != null) start = 6;
        if (_countryCode != null) start = 7; // done
        if (start > 6) start = 6;
        _step = start;
      } else {
        _step = _googleMode ? 2 : 0;
      }
    }
    if (_googleMode && _step < 2) _step = 2;
  }

  @override
  void dispose() {
    _usernameTimer?.cancel();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    super.dispose();
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _advance() async {
    if (_busy) return;
    final AppLocalizations l10n = AppLocalizations.of(context);

    switch (_step) {
      case 0:
        final String? e = validateEmail(l10n, _emailCtrl.text);
        if (e != null) {
          _showError(e);
          return;
        }
        _email = _emailCtrl.text.trim();
        break;
      case 1:
        final String p = _passwordCtrl.text;
        if (p.length < 8 ||
            !RegExp(r'[A-Za-z]').hasMatch(p) ||
            !RegExp(r'[0-9]').hasMatch(p) ||
            !RegExp(r'[^A-Za-z0-9]').hasMatch(p)) {
          _showError(l10n.authPasswordTooShort);
          return;
        }
        if (_confirmCtrl.text != p) {
          _showError(l10n.authPasswordMismatch);
          return;
        }
        _password = p;
        if (!_googleMode) {
          // Create account now
          setState(() => _busy = true);
          try {
            await ref.read(authControllerProvider.notifier).registerWithEmail(
                  email: _email,
                  password: _password,
                );
          } on AuthFailure catch (failure) {
            _showError(authFailureMessage(l10n, failure));
            setState(() => _busy = false);
            if (failure is AuthEmailInUseFailure) {
              setState(() => _step = 0);
            }
            return;
          } catch (_) {
            _showError(l10n.authErrorUnknown);
            setState(() => _busy = false);
            return;
          }
          setState(() => _busy = false);
        }
        break;
      case 2:
        final String? e = validateDisplayName(l10n, _nameCtrl.text);
        if (e != null) {
          _showError(e);
          return;
        }
        _displayName = _nameCtrl.text.trim();
        break;
      case 3:
        if (_usernameAvailable != true) {
          _showError(l10n.authUsernameInvalid);
          return;
        }
        _username = _usernameCtrl.text.trim().toLowerCase();
        break;
      case 4:
        // photo optional
        break;
      case 5:
        if (_birthYear == null) {
          _showError(l10n.authErrorUnknown);
          return;
        }
        if (!isOldEnough(_computeAge())) {
          _showError(l10n.authErrorAgeRestricted);
          return;
        }
        break;
      case 6:
        if (_countryCode == null) {
          _showError(l10n.authErrorUnknown);
          return;
        }
        await _commitProfile();
        return;
    }

    if (_step < 6) setState(() => _step++);
  }

  Future<void> _commitProfile() async {
    setState(() => _busy = true);
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      await ref.read(authControllerProvider.notifier).updateProfile(
            displayName: _displayName,
            username: _username,
            avatarUrl: _avatarDataUrl,
          );
      final int age = _computeAge();
      await ref.read(authControllerProvider.notifier).updateDetails(
        age: age,
        birthDate: _birthDate(),
        countryCode: _countryCode,
        profileComplete: true,
      );
      if (!mounted) return;
      if (widget.resumeMode || _googleMode) {
        context.go(AppRoutes.latest);
      } else {
        context.go(AppRoutes.verifyEmail);
      }
    } on AuthFailure catch (failure) {
      _showError(authFailureMessage(l10n, failure));
      if (failure is AuthUsernameTakenFailure) {
        setState(() => _step = 3);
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
    try {
      final XFile? picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 88,
      );
      if (picked == null || !mounted) return;
      final CroppedFile? cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: <PlatformUiSettings>[
          AndroidUiSettings(
            toolbarTitle: 'قص الصورة',
            toolbarColor: Theme.of(context).colorScheme.primary,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
          ),
          IOSUiSettings(title: 'قص الصورة', aspectRatioLockEnabled: true),
        ],
      );
      if (cropped == null || !mounted) return;
      final List<int> compressed =
          await FlutterImageCompress.compressWithFile(
        cropped.path,
        minWidth: 256,
        minHeight: 256,
        quality: 70,
        format: CompressFormat.jpeg,
      ) ??
          await picked.readAsBytes();
      if (!mounted) return;
      setState(() => _avatarDataUrl =
          'data:image/jpeg;base64,${base64Encode(compressed)}');
    } catch (e) {
      if (mounted) _showError('تعذّر اختيار الصورة: $e');
    }
  }

  Future<void> _pickBirthDate() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DateTime now = DateTime.now();
    int year = _birthYear ?? (now.year - 20);
    int month = _birthMonth ?? 1;
    int day = _birthDay ?? 1;
    final result = await AppSheets.raw<List<int>>(
      context,
      builder: (BuildContext context) => _BirthDateSheet(
        year: year,
        month: month,
        day: day,
        title: l10n.agePickerTitle,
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

  void _onUsernameChanged(String value) {
    _usernameTimer?.cancel();
    final String text = normalizeUsername(value);
    final String? reason = usernameInvalidReason(text);
    if (text.isEmpty) {
      setState(() {
        _usernameAvailable = null;
        _usernameReason = null;
        _suggestions = const <String>[];
      });
      return;
    }
    if (reason != null) {
      setState(() {
        _usernameAvailable = false;
        _usernameReason = reason;
        _suggestions = const <String>[];
      });
      return;
    }
    setState(() {
      _checkingUsername = true;
      _usernameAvailable = null;
      _usernameReason = null;
    });
    _usernameTimer = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted) return;
      try {
        final bool available = await ref
            .read(authControllerProvider.notifier)
            .checkUsernameAvailable(text);
        if (!mounted) return;
        setState(() {
          _checkingUsername = false;
          _usernameAvailable = available;
          if (!available) {
            _suggestions = suggestUsernames(text, _nameCtrl.text.trim());
          } else {
            _suggestions = const <String>[];
          }
        });
      } catch (_) {
        if (!mounted) return;
        setState(() => _checkingUsername = false);
      }
    });
  }

  void _back() {
    if (_step > 0) {
      setState(() => _step--);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.signIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return AuthScaffold(
      showBack: true,
      onBack: _back,
      children: <Widget>[
        const SizedBox(height: AppSpacing.lg),
        LinearProgressIndicator(
          value: (_step + 1) / 7,
          backgroundColor: scheme.surfaceContainerHighest,
          valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.registerTitle,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        ..._buildCompletedRows(theme, scheme, l10n),
        _buildActiveStep(theme, scheme, l10n),
        const SizedBox(height: AppSpacing.xl),
        AuthPrimaryButton(
          label: _step == 6 ? l10n.registerAction : 'التالي',
          loading: _busy,
          onPressed: _busy ? null : _advance,
        ),
      ],
    );
  }

  List<Widget> _buildCompletedRows(
    ThemeData theme,
    ColorScheme scheme,
    AppLocalizations l10n,
  ) {
    final List<Widget> rows = <Widget>[];
    if (_step > 0) {
      rows.add(_collapsedRow(theme, scheme, 'البريد', _email, () {
        setState(() => _step = 0);
      }));
    }
    if (_step > 1) {
      rows.add(_collapsedRow(theme, scheme, 'كلمة المرور', '••••••••', () {
        setState(() => _step = 1);
      }));
    }
    if (_step > 2) {
      rows.add(_collapsedRow(theme, scheme, l10n.labelDisplayName, _displayName,
          () {
        setState(() => _step = 2);
      }));
    }
    if (_step > 3) {
      rows.add(_collapsedRow(theme, scheme, l10n.labelUsername, '@$_username',
          () {
        setState(() => _step = 3);
      }));
    }
    if (_step > 4 && _avatarDataUrl != null) {
      rows.add(_collapsedRow(theme, scheme, 'الصورة', '✓', () {
        setState(() => _step = 4);
      }));
    }
    if (_step > 5 && _birthYear != null) {
      rows.add(_collapsedRow(
          theme, scheme, l10n.ageLabel, '$_birthDay/$_birthMonth/$_birthYear',
          () {
        setState(() => _step = 5);
      }));
    }
    if (rows.isNotEmpty) rows.add(const SizedBox(height: AppSpacing.sm));
    return rows;
  }

  Widget _collapsedRow(
    ThemeData theme,
    ColorScheme scheme,
    String label,
    String value,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: <Widget>[
            Icon(PhosphorIconsRegular.checkCircle,
                size: 16, color: scheme.primary),
            const SizedBox(width: AppSpacing.xs),
            Text(label,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const Spacer(),
            Text(value,
                style: theme.textTheme.bodySmall
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(width: AppSpacing.xs),
            Icon(PhosphorIconsRegular.pencilSimple,
                size: 14, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveStep(
    ThemeData theme,
    ColorScheme scheme,
    AppLocalizations l10n,
  ) {
    switch (_step) {
      case 0:
        return AuthTextField(
          controller: _emailCtrl,
          label: l10n.labelEmail,
          icon: PhosphorIconsRegular.envelopeSimple,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const <String>[AutofillHints.email],
          enabled: !_busy,
          onChanged: (_) => setState(() {}),
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AuthTextField(
              controller: _passwordCtrl,
              label: l10n.labelPassword,
              icon: PhosphorIconsRegular.lockSimple,
              obscureText: _obscure,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.newPassword],
              enabled: !_busy,
              visibilityLabel: l10n.passwordVisibility,
              onToggleVisibility: () => setState(() => _obscure = !_obscure),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.sm),
            _passwordChecklist(theme, scheme, l10n, _passwordCtrl.text),
            const SizedBox(height: AppSpacing.sm),
            AuthTextField(
              controller: _confirmCtrl,
              label: l10n.labelConfirmPassword,
              icon: PhosphorIconsRegular.lockSimple,
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              enabled: !_busy,
              visibilityLabel: l10n.passwordVisibility,
              onToggleVisibility: () => setState(() => _obscure = !_obscure),
              onChanged: (_) => setState(() {}),
            ),
          ],
        );
      case 2:
        return AuthTextField(
          controller: _nameCtrl,
          label: l10n.labelDisplayName,
          icon: PhosphorIconsRegular.user,
          textInputAction: TextInputAction.next,
          autofillHints: const <String>[AutofillHints.name],
          enabled: !_busy,
          onChanged: (_) => setState(() {}),
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AuthTextField(
              controller: _usernameCtrl,
              label: l10n.labelUsername,
              icon: PhosphorIconsRegular.at,
              prefixText: '@',
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.username],
              enabled: !_busy,
              inputFormatters: <TextInputFormatter>[
                TextInputFormatter.withFunction(
                  (TextEditingValue oldValue, TextEditingValue newValue) =>
                      newValue.copyWith(
                    text: formatUsernameInput(newValue.text),
                    selection: TextSelection.collapsed(
                      offset: formatUsernameInput(newValue.text).length,
                    ),
                  ),
                ),
              ],
              onChanged: _onUsernameChanged,
            ),
            if (_checkingUsername ||
                _usernameAvailable != null ||
                _usernameReason != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppSpacing.xs,
                  bottom: AppSpacing.xs,
                ),
                child: Row(
                  children: <Widget>[
                    if (_checkingUsername)
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else if (_usernameAvailable == true)
                      Icon(PhosphorIconsRegular.check,
                          size: 14, color: const Color(0xFF3FA45B))
                    else
                      Icon(PhosphorIconsRegular.x,
                          size: 14, color: scheme.error),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _checkingUsername
                            ? l10n.usernameChecking
                            : (_usernameAvailable == true
                                ? l10n.usernameAvailable
                                : (_usernameReason != null
                                    ? usernameReasonMessage(l10n, _usernameReason!)
                                    : l10n.usernameTaken)),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: _usernameAvailable == true
                              ? const Color(0xFF3FA45B)
                              : scheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (_suggestions.isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppSpacing.xs,
                  bottom: AppSpacing.sm,
                ),
                child: Wrap(
                  spacing: AppSpacing.xs,
                  children: <Widget>[
                    for (final String s in _suggestions)
                      ActionChip(
                        label: Text(
                          s,
                          style: const TextStyle(
                            color: Color(0xFF3E7BFA),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor: const Color(0xFF3E7BFA).withValues(alpha: 0.12),
                        side: const BorderSide(color: Color(0xFF3E7BFA)),
                        onPressed: () {
                          _usernameCtrl.text = s;
                          _onUsernameChanged(s);
                        },
                      ),
                  ],
                ),
              ),
          ],
        );
      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: CircleAvatar(
                radius: 48,
                backgroundColor: scheme.surfaceContainerHighest,
                backgroundImage: _avatarDataUrl == null
                    ? null
                    : MemoryImage(
                        base64Decode(_avatarDataUrl!.split(',').last),
                      ),
                child: _avatarDataUrl == null
                    ? Icon(
                        PhosphorIconsRegular.user,
                        size: 40,
                        color: scheme.onSurfaceVariant,
                      )
                    : null,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _pickPhoto,
              icon: const Icon(PhosphorIconsRegular.imageSquare),
              label: const Text('اختيار صورة (اختياري)'),
            ),
            TextButton(
              onPressed: () => _advance(),
              child: const Text('تخطي'),
            ),
          ],
        );
      case 5:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            OutlinedButton(
              onPressed: _pickBirthDate,
              child: Text(_birthYear == null
                  ? 'اختيار تاريخ الميلاد'
                  : '$_birthDay/$_birthMonth/$_birthYear'),
            ),
            if (_birthYear != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  'العمر: ${_computeAge()}',
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        );
      case 6:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            DropdownButtonFormField<String>(
              initialValue: _countryCode,
              items: <DropdownMenuItem<String>>[
                for (final _Country c in _countries)
                  DropdownMenuItem<String>(
                    value: c.code,
                    child: Text('${c.flag}  ${c.arabic}'),
                  ),
              ],
              onChanged: (String? v) =>
                  setState(() => _countryCode = v),
              decoration: const InputDecoration(labelText: 'الدولة'),
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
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
      MapEntry<String, bool>(l10n.passwordRuleLetter,
          RegExp(r'[A-Za-z]').hasMatch(password)),
      MapEntry<String, bool>(l10n.passwordRuleNumber,
          RegExp(r'[0-9]').hasMatch(password)),
      MapEntry<String, bool>(l10n.passwordRuleSymbol,
          RegExp(r'[^A-Za-z0-9]').hasMatch(password)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final MapEntry<String, bool> e in items)
          Row(
            children: <Widget>[
              Icon(
                e.value ? PhosphorIconsFill.check : PhosphorIconsRegular.circle,
                size: 14,
                color: e.value ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                e.key,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: e.value ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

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

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final int currentYear = DateTime.now().year;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xl,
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
          Text(widget.title, textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 180,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: ListWheelScrollView.useDelegate(
                    itemExtent: 40,
                    controller: FixedExtentScrollController(
                        initialItem: _year - 1940),
                    onSelectedItemChanged: (int i) =>
                        setState(() => _year = 1940 + i),
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: currentYear - 1940 + 1,
                      builder: (BuildContext c, int i) => Center(
                        child: Text('${1940 + i}',
                            style: theme.textTheme.titleMedium),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListWheelScrollView.useDelegate(
                    itemExtent: 40,
                    controller: FixedExtentScrollController(
                        initialItem: _month - 1),
                    onSelectedItemChanged: (int i) =>
                        setState(() => _month = i + 1),
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: 12,
                      builder: (BuildContext c, int i) => Center(
                        child: Text('${i + 1}',
                            style: theme.textTheme.titleMedium),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListWheelScrollView.useDelegate(
                    itemExtent: 40,
                    controller: FixedExtentScrollController(
                        initialItem: _day - 1),
                    onSelectedItemChanged: (int i) =>
                        setState(() => _day = i + 1),
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: 31,
                      builder: (BuildContext c, int i) => Center(
                        child: Text('${i + 1}',
                            style: theme.textTheme.titleMedium),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(<int>[_year, _month, _day]),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 48),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadii.pillShape,
              ),
            ),
            child: Text(widget.action),
          ),
        ],
      ),
    );
  }
}