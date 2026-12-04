import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/widgets/app_avatar.dart';
import 'package:anilord/features/auth/domain/app_user.dart';
import 'package:anilord/features/auth/domain/auth_failure.dart';
import 'package:anilord/features/auth/presentation/auth_controller.dart';
import 'package:anilord/features/auth/presentation/auth_failure_text.dart';
import 'package:anilord/features/auth/presentation/auth_validators.dart';
import 'package:anilord/features/auth/presentation/widgets/auth_text_field.dart';

Future<void> showEditProfileSheet(BuildContext context, AppUser user) {
  final ColorScheme scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: scheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadii.extraLarge),
      ),
    ),
    builder: (BuildContext context) => _EditProfileSheet(user: user),
  );
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet({required this.user});

  final AppUser user;

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.user.displayName,
  );
  late final TextEditingController _username = TextEditingController(
    text: widget.user.username ?? '',
  );
  final FocusNode _usernameFocus = FocusNode();

  String? _avatarPath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _avatarPath = widget.user.avatarUrl;
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _usernameFocus.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      final XFile? picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 88,
      );
      if (picked == null) return;
      final Directory directory = await getApplicationSupportDirectory();
      final File target = File('${directory.path}/avatar_${widget.user.id}.jpg');
      await target.writeAsBytes(await picked.readAsBytes(), flush: true);
      if (!mounted) return;
      setState(() => _avatarPath = target.path);
    } on Object {
      if (!mounted) return;
      _message(l10n.avatarPickFailed);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final FormState? form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updateProfile(
            displayName: _name.text.trim(),
            username: _username.text.trim().toLowerCase(),
            avatarUrl: _avatarPath,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      _message(l10n.profileSaved);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      _message(authFailureMessage(l10n, failure));
    } on Object {
      if (!mounted) return;
      _message(l10n.authErrorUnknown);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Padding(
      padding: EdgeInsetsDirectional.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Form(
          key: _formKey,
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
                l10n.editProfile,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    AppAvatar(avatarUrl: _avatarPath),
                    PositionedDirectional(
                      end: -2,
                      bottom: -2,
                      child: Material(
                        color: scheme.primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: _pickAvatar,
                          customBorder: const CircleBorder(),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              PhosphorIconsRegular.camera,
                              size: 16,
                              color: scheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Center(
                child: TextButton(
                  onPressed: _pickAvatar,
                  child: Text(
                    l10n.avatarChange,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AuthTextField(
                controller: _name,
                label: l10n.labelDisplayName,
                icon: PhosphorIconsRegular.user,
                textInputAction: TextInputAction.next,
                nextFocus: _usernameFocus,
                validator: (String? value) => validateDisplayName(l10n, value),
              ),
              const SizedBox(height: AppSpacing.md),
              AuthTextField(
                controller: _username,
                focusNode: _usernameFocus,
                label: l10n.labelUsername,
                icon: PhosphorIconsRegular.at,
                prefixText: '@',
                textInputAction: TextInputAction.done,
                validator: (String? value) => validateUsername(l10n, value),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.pillShape,
                  ),
                  textStyle: theme.textTheme.labelLarge,
                ),
                child: _saving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.onPrimary,
                        ),
                      )
                    : Text(l10n.editProfileAction),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
