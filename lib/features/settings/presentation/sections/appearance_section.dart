import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import 'package:anilord/core/l10n/generated/app_localizations.dart';
import 'package:anilord/core/l10n/locale_controller.dart';
import 'package:anilord/core/settings/content_preferences.dart';
import 'package:anilord/core/settings/app_settings.dart';
import 'package:anilord/core/theme/app_tokens.dart';
import 'package:anilord/core/theme/theme_controller.dart';
import 'package:anilord/features/settings/presentation/widgets/settings_group.dart';
import 'package:anilord/features/settings/presentation/widgets/settings_sheets.dart';

String _kindLabel(AppLocalizations l10n, ContentKind kind) =>
    switch (kind) {
      ContentKind.anime => l10n.contentAnime,
      ContentKind.dubbed => l10n.contentDubbed,
      ContentKind.cartoons => l10n.contentCartoons,
    };

Future<void> _selectContent(
  BuildContext context,
  WidgetRef ref,
  AppLocalizations l10n,
) async {
  final ThemeData theme = Theme.of(context);
  Set<ContentKind> draft = <ContentKind>{
    ...ref.read(contentPreferencesProvider).kinds,
  };
  await showModalBottomSheet<void>(
    useRootNavigator: true,
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadii.extraLarge),
      ),
    ),
    builder: (BuildContext context) => StatefulBuilder(
      builder: (BuildContext context, StateSetter setSheet) {
        final bool all = draft.length == ContentKind.values.length;
        void toggle(ContentKind kind) {
          setSheet(() {
            if (all) {
              draft = <ContentKind>{kind};
            } else if (!draft.remove(kind)) {
              draft.add(kind);
            }
            if (draft.isEmpty) draft = <ContentKind>{kind};
          });
        }

        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.contentTitle,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              CheckboxListTile(
                value: all,
                onChanged: (_) => setSheet(
                  () => draft = all
                      ? <ContentKind>{ContentKind.anime}
                      : <ContentKind>{...ContentKind.values},
                ),
                title: Text(l10n.contentAll),
                contentPadding: EdgeInsets.zero,
              ),
              for (final ContentKind kind in ContentKind.values)
                CheckboxListTile(
                  value: draft.contains(kind),
                  onChanged: all ? null : (_) => toggle(kind),
                  title: Text(_kindLabel(l10n, kind)),
                  contentPadding: EdgeInsets.zero,
                ),
              const SizedBox(height: AppSpacing.sm),
              FilledButton(
                onPressed: () async {
                  await ref
                      .read(contentPreferencesProvider.notifier)
                      .select(draft);
                  if (context.mounted) Navigator.of(context).pop();
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.pillShape,
                  ),
                ),
                child: Text(l10n.settingsApply),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class AppearanceSection extends ConsumerWidget {
  const AppearanceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Locale locale = ref.watch(localeControllerProvider);
    final AppThemeMode themeMode = ref.watch(themeControllerProvider);
    final bool amoled = ref.watch(amoledModeProvider);
    final AppSettings settings = ref.watch(appSettingsProvider);

    final bool isDark = theme.brightness == Brightness.dark;

    final String themeLabel = switch (themeMode) {
      AppThemeMode.system => l10n.themeSystem,
      AppThemeMode.light => l10n.themeLight,
      AppThemeMode.dark => l10n.themeDark,
    };
    final String sizeLabel = switch (settings.textScale) {
      AppTextScale.small => l10n.fontSizeSmall,
      AppTextScale.normal => l10n.fontSizeDefault,
      AppTextScale.large => l10n.fontSizeLarge,
    };
    final String layoutLabel =
        settings.cardLayout == AnimeCardLayout.grid
        ? l10n.cardLayoutGrid
        : l10n.cardLayoutList;
    final ContentPreferences content = ref.watch(contentPreferencesProvider);
    final String contentLabel = content.kinds.length == ContentKind.values.length
        ? l10n.contentAll
        : <ContentKind>[
            for (final ContentKind kind in ContentKind.values)
              if (content.kinds.contains(kind)) kind,
          ].map((ContentKind kind) => _kindLabel(l10n, kind)).join(' · ');

    return SettingsSection(
      title: l10n.settingsSectionAppearance,
      children: <Widget>[
        SettingsRow(
          icon: PhosphorIconsRegular.translate,
          title: l10n.settingsLanguage,
          value: locale.languageCode == 'en'
              ? l10n.languageEnglish
              : l10n.languageArabic,
          onTap: () async {
            final String? code = await showSettingsChoiceSheet<String>(
              context,
              title: l10n.settingsLanguage,
              selected: locale.languageCode,
              options: <ChoiceOption<String>>[
                ChoiceOption<String>(
                  value: 'ar',
                  label: l10n.languageArabic,
                ),
                ChoiceOption<String>(
                  value: 'en',
                  label: l10n.languageEnglish,
                ),
              ],
            );
            if (code == null) return;
            await ref
                .read(localeControllerProvider.notifier)
                .select(Locale(code));
          },
        ),
        SettingsRow(
          icon: PhosphorIconsRegular.moon,
          title: l10n.settingsTheme,
          value: themeLabel,
          onTap: () async {
            final AppThemeMode? mode =
                await showSettingsChoiceSheet<AppThemeMode>(
                  context,
                  title: l10n.settingsTheme,
                  selected: themeMode,
                  options: <ChoiceOption<AppThemeMode>>[
                    ChoiceOption<AppThemeMode>(
                      value: AppThemeMode.system,
                      label: l10n.themeSystem,
                    ),
                    ChoiceOption<AppThemeMode>(
                      value: AppThemeMode.light,
                      label: l10n.themeLight,
                    ),
                    ChoiceOption<AppThemeMode>(
                      value: AppThemeMode.dark,
                      label: l10n.themeDark,
                    ),
                  ],
                );
            if (mode == null) return;
            await ref.read(themeControllerProvider.notifier).select(mode);
          },
        ),
        SettingsSwitchRow(
          icon: PhosphorIconsRegular.sparkle,
          title: l10n.settingsAmoled,
          subtitle: l10n.settingsAmoledHint,
          value: amoled,
          enabled: isDark,
          onChanged: (bool value) =>
              ref.read(amoledModeProvider.notifier).setEnabled(value),
        ),
        SettingsRow(
          icon: PhosphorIconsRegular.textT,
          title: l10n.settingsFontSize,
          value: sizeLabel,
          onTap: () async {
            final AppTextScale? scale =
                await showSettingsChoiceSheet<AppTextScale>(
                  context,
                  title: l10n.settingsFontSize,
                  selected: settings.textScale,
                  options: <ChoiceOption<AppTextScale>>[
                    ChoiceOption<AppTextScale>(
                      value: AppTextScale.small,
                      label: l10n.fontSizeSmall,
                    ),
                    ChoiceOption<AppTextScale>(
                      value: AppTextScale.normal,
                      label: l10n.fontSizeDefault,
                    ),
                    ChoiceOption<AppTextScale>(
                      value: AppTextScale.large,
                      label: l10n.fontSizeLarge,
                    ),
                  ],
                );
            if (scale == null) return;
            await ref.read(appSettingsProvider.notifier).setTextScale(scale);
          },
        ),
        SettingsRow(
          icon: PhosphorIconsRegular.squaresFour,
          title: l10n.settingsCardLayout,
          value: layoutLabel,
          onTap: () async {
            final AnimeCardLayout? layout =
                await showSettingsChoiceSheet<AnimeCardLayout>(
                  context,
                  title: l10n.settingsCardLayout,
                  selected: settings.cardLayout,
                  options: <ChoiceOption<AnimeCardLayout>>[
                    ChoiceOption<AnimeCardLayout>(
                      value: AnimeCardLayout.list,
                      label: l10n.cardLayoutList,
                    ),
                    ChoiceOption<AnimeCardLayout>(
                      value: AnimeCardLayout.grid,
                      label: l10n.cardLayoutGrid,
                    ),
                  ],
                );
            if (layout == null) return;
            await ref.read(appSettingsProvider.notifier).setCardLayout(layout);
          },
        ),
        SettingsRow(
          icon: PhosphorIconsRegular.television,
          title: l10n.contentTitle,
          value: contentLabel,
          onTap: () => _selectContent(context, ref, l10n),
        ),
      ],
    );
  }
}
