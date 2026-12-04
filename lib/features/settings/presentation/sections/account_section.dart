import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/features/auth/domain/app_user.dart';
import 'package:anilord/features/auth/presentation/auth_controller.dart';
import 'package:anilord/features/settings/presentation/widgets/settings_group.dart';

class AccountSection extends ConsumerWidget {
  const AccountSection({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    FocusScope.of(context).unfocus();

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.signOutTitle),
        content: Text(l10n.signOutBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
              minimumSize: const Size(0, 38),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadii.pillShape,
              ),
              textStyle: theme.textTheme.labelLarge,
            ),
            child: Text(l10n.signOutAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(authControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppUser? user = ref.watch(authControllerProvider).asData?.value;
    if (user == null || user.isGuest) return const SizedBox.shrink();
    final AppLocalizations l10n = AppLocalizations.of(context);

    return SettingsSection(
      children: <Widget>[
        SettingsRow(
          icon: PhosphorIconsRegular.signOut,
          title: l10n.signOutAction,
          destructive: true,
          onTap: () => _signOut(context, ref),
        ),
      ],
    );
  }
}
