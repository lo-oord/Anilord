import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/router/app_router.dart';
import 'package:anilord/core/theme/app_tokens.dart';

/// The title screen, opened from every card and the hero. Its content is built
/// in a later stage; for now it only offers the way back.
class AnimeDetailsScreen extends StatelessWidget {
  const AnimeDetailsScreen({this.opaque, super.key});

  final String? opaque;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: IconButton(
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go(AppRoutes.latest),
              tooltip: l10n.backLabel,
              icon: const Icon(PhosphorIconsRegular.arrowLeft),
            ),
          ),
        ),
      ),
    );
  }
}
