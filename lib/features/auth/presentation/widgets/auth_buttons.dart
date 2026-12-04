import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/theme/app_tokens.dart';

/// The main action: a full-width pill in brand red, with a small inline
/// spinner while it waits.
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        disabledBackgroundColor: scheme.primary.withValues(alpha: 0.55),
        disabledForegroundColor: scheme.onPrimary.withValues(alpha: 0.9),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.pillShape,
        ),
        textStyle: theme.textTheme.labelLarge,
      ),
      child: AnimatedSwitcher(
        duration: AppDurations.fast,
        child: loading
            ? SizedBox(
                key: const ValueKey<String>('spinner'),
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.onPrimary,
                ),
              )
            : Text(label, key: ValueKey<String>(label)),
      ),
    );
  }
}

/// The secondary action: a neutral outlined pill with the Google mark, still
/// reading as Google's own button without Google colours.
class AuthGoogleButton extends StatelessWidget {
  const AuthGoogleButton({
    required this.label,
    required this.onPressed,
    this.enabled = true,
    this.loading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool enabled;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return OutlinedButton(
      onPressed: enabled && !loading ? onPressed : null,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: scheme.onSurface,
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.8),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.pillShape,
        ),
        textStyle: theme.textTheme.labelLarge,
      ),
      child: AnimatedSwitcher(
        duration: AppDurations.fast,
        child: loading
            ? SizedBox(
                key: const ValueKey<String>('spinner'),
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.onSurfaceVariant,
                ),
              )
            : Row(
                key: ValueKey<String>(label),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIconsRegular.googleLogo,
                    size: 20,
                    color: scheme.onSurface,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(child: Text(label)),
                ],
              ),
      ),
    );
  }
}

/// A thin divider with one short word in the middle.
class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}

/// The quiet prompt at the bottom of the auth screens.
class AuthFooterPrompt extends StatelessWidget {
  const AuthFooterPrompt({
    required this.prompt,
    required this.action,
    required this.onPressed,
    super.key,
  });

  final String prompt;
  final String action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size.fromHeight(44),
        textStyle: theme.textTheme.labelMedium,
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: prompt,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            TextSpan(
              text: action,
              style: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
