import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/financial_report_model.dart';

/// Libellé de section interne à la feuille claire.
class FinancialReportSectionLabel extends StatelessWidget {
  const FinancialReportSectionLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
    );
  }
}

/// Carte de présentation de l'unique rapport réellement disponible en 10A.
class FinancialReportTypeCard extends StatelessWidget {
  const FinancialReportTypeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spaceLG),
      decoration: BoxDecoration(
        color: AppColors.surfaceLightCard,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.borderLightSubtle),
        boxShadow: AppDimensions.lightCardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.infoBgSubtle,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.picture_as_pdf_outlined,
              color: AppColors.info,
              size: 24,
            ),
          ),
          const SizedBox(width: AppDimensions.spaceMD),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Rapport financier de période',
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spaceSM),
                    const _Badge(label: 'PDF'),
                  ],
                ),
                const SizedBox(height: AppDimensions.spaceXS),
                Text(
                  'Recettes, dépenses, solde et répartitions par catégorie, '
                  'calculés côté serveur pour la période choisie.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppDimensions.spaceMD),
                const Wrap(
                  spacing: AppDimensions.spaceSM,
                  runSpacing: AppDimensions.spaceXS,
                  children: [
                    _MetaPill(label: 'A4'),
                    _MetaPill(label: 'Par devise'),
                    _MetaPill(label: 'Détails optionnels'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sélection de période : raccourcis + deux champs de date.
class FinancialReportPeriodSection extends StatelessWidget {
  const FinancialReportPeriodSection({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.selectedPreset,
    required this.onSelectPreset,
    required this.onPickStartDate,
    required this.onPickEndDate,
    this.startDateKey,
    this.endDateKey,
  });

  final DateTime startDate;
  final DateTime endDate;
  final FinancialReportPeriodPreset? selectedPreset;
  final ValueChanged<FinancialReportPeriodPreset> onSelectPreset;
  final VoidCallback onPickStartDate;
  final VoidCallback onPickEndDate;
  final Key? startDateKey;
  final Key? endDateKey;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final validation = FinancialReportRequest.validatePeriod(
      startDate,
      endDate,
    );
    final days = validation == null
        ? endDate.difference(startDate).inDays + 1
        : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FinancialReportSectionLabel('Période du rapport'),
        const SizedBox(height: AppDimensions.spaceXS),
        Text(
          'Choisissez un raccourci ou ajustez les deux dates.',
          style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppDimensions.spaceMD),
        Wrap(
          spacing: AppDimensions.spaceSM,
          runSpacing: AppDimensions.spaceSM,
          children: [
            for (final preset in FinancialReportPeriodPreset.values)
              _SelectableChip(
                label: preset.label,
                selected: selectedPreset == preset,
                onTap: () => onSelectPreset(preset),
              ),
          ],
        ),
        const SizedBox(height: AppDimensions.spaceMD),
        LayoutBuilder(
          builder: (context, constraints) {
            final fields = [
              _DateField(
                key: startDateKey,
                label: 'Du',
                date: startDate,
                onTap: onPickStartDate,
              ),
              _DateField(
                key: endDateKey,
                label: 'Au',
                date: endDate,
                onTap: onPickEndDate,
              ),
            ];

            if (constraints.maxWidth < 340) {
              return Column(
                children: [
                  fields.first,
                  const SizedBox(height: AppDimensions.spaceSM),
                  fields.last,
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: fields.first),
                const SizedBox(width: AppDimensions.spaceSM),
                Expanded(child: fields.last),
              ],
            );
          },
        ),
        const SizedBox(height: AppDimensions.spaceSM),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              validation == null
                  ? Icons.event_available_outlined
                  : Icons.error_outline_rounded,
              size: 16,
              color: validation == null ? AppColors.success : AppColors.error,
            ),
            const SizedBox(width: AppDimensions.spaceXS),
            Expanded(
              child: Text(
                validation ??
                    '${FinancialReportDateFormatter.longDate(startDate)} — '
                        '${FinancialReportDateFormatter.longDate(endDate)} '
                        '· $days jour${days > 1 ? "s" : ""}',
                style: textTheme.bodySmall?.copyWith(
                  color: validation == null
                      ? AppColors.textSecondary
                      : AppColors.error,
                  fontWeight: validation == null
                      ? FontWeight.w400
                      : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Choix de devise : toutes, USD ou CDF.
class FinancialReportCurrencySelector extends StatelessWidget {
  const FinancialReportCurrencySelector({
    super.key,
    required this.selectedCode,
    required this.onSelect,
    this.options = FinancialReportCurrencyOption.seededDefaults,
  });

  final String? selectedCode;
  final ValueChanged<String?> onSelect;
  final List<FinancialReportCurrencyOption> options;

  static Key keyFor(String? code) =>
      Key('report_currency_${code?.toUpperCase() ?? 'all'}');

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FinancialReportSectionLabel('Devise'),
        const SizedBox(height: AppDimensions.spaceXS),
        Text(
          'Sans filtre, le PDF contient une section indépendante par devise, '
          'sans conversion ni total inter-devises.',
          style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppDimensions.spaceMD),
        Wrap(
          spacing: AppDimensions.spaceSM,
          runSpacing: AppDimensions.spaceSM,
          children: [
            for (final option in options)
              _SelectableChip(
                key: keyFor(option.code),
                label: option.label,
                selected: selectedCode == option.code,
                onTap: () => onSelect(option.code),
              ),
          ],
        ),
      ],
    );
  }
}

/// Option d'inclusion du détail chronologique.
class FinancialReportDetailsOption extends StatelessWidget {
  const FinancialReportDetailsOption({
    super.key,
    required this.value,
    required this.onChanged,
    this.switchKey,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Key? switchKey;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spaceMD,
        AppDimensions.spaceSM,
        AppDimensions.spaceSM,
        AppDimensions.spaceSM,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceLightCard,
        borderRadius: AppDimensions.borderRadiusInput,
        border: Border.all(color: AppColors.borderLightSubtle),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 20,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: AppDimensions.spaceMD),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Inclure le détail des opérations',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Ajoute la liste chronologique des contributions et dépenses '
                  'actives. Désactivé par défaut.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            key: switchKey,
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

/// Carte d'erreur (génération, validation ou réponse serveur).
class FinancialReportErrorCard extends StatelessWidget {
  const FinancialReportErrorCard({
    super.key,
    required this.message,
    this.details = const [],
    this.onRetry,
    this.retryKey,
  });

  final String message;
  final List<String> details;
  final VoidCallback? onRetry;
  final Key? retryKey;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      key: key,
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spaceLG),
      decoration: BoxDecoration(
        color: AppColors.errorBgSubtle,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 22,
                color: AppColors.error,
              ),
              const SizedBox(width: AppDimensions.spaceSM),
              Expanded(
                child: Text(
                  message,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.spaceSM),
            for (final detail in details)
              Padding(
                padding: const EdgeInsets.only(
                  left: 30,
                  bottom: AppDimensions.spaceXS,
                ),
                child: Text(
                  '• $detail',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: AppDimensions.spaceSM),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: retryKey,
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Réessayer'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Carte de succès avec actions Ouvrir / Partager.
class FinancialReportResultCard extends StatelessWidget {
  const FinancialReportResultCard({
    super.key,
    required this.document,
    required this.savedFile,
    required this.storageError,
    required this.isOpening,
    required this.isSharing,
    required this.onOpen,
    required this.onShare,
    required this.onReset,
    this.onRetrySave,
  });

  final FinancialReportDocument document;
  final SavedFinancialReport? savedFile;
  final String? storageError;
  final bool isOpening;
  final bool isSharing;

  /// `null` désactive l'action (autre action en cours ou indisponible).
  final VoidCallback? onOpen;
  final VoidCallback? onShare;
  final VoidCallback onReset;
  final VoidCallback? onRetrySave;

  static const Key openButtonKey = Key('report_open_button');
  static const Key shareButtonKey = Key('report_share_button');
  static const Key resetButtonKey = Key('report_reset_button');
  static const Key retrySaveButtonKey = Key('report_retry_save_button');

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final request = document.request;
    final currencyLabel =
        request.normalizedCurrencyCode ?? 'Toutes les devises';

    return Container(
      key: key,
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spaceLG),
      decoration: BoxDecoration(
        color: AppColors.surfaceLightCard,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.success.withValues(alpha: 0.45)),
        boxShadow: AppDimensions.lightCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.successBgSubtle,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.check_circle_outline_rounded,
                  color: AppColors.success,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppDimensions.spaceMD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rapport généré',
                      style: textTheme.titleMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      savedFile != null
                          ? 'PDF enregistré sur l\'appareil.'
                          : 'PDF généré, enregistrement en attente.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const _Badge(label: 'PDF', tone: _BadgeTone.success),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppDimensions.spaceMD),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: AppDimensions.borderRadiusInput,
              border: Border.all(color: AppColors.borderLightSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  savedFile?.fileName ?? document.fileName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppDimensions.spaceSM),
                _MetaLine(
                  icon: Icons.event_outlined,
                  label: request.periodLabel,
                ),
                _MetaLine(icon: Icons.payments_outlined, label: currencyLabel),
                _MetaLine(
                  icon: Icons.tune_rounded,
                  label: request.includeDetails
                      ? 'Détail des opérations inclus'
                      : 'Synthèse par catégorie uniquement',
                ),
                _MetaLine(
                  icon: Icons.data_usage_rounded,
                  label: FinancialReportDateFormatter.fileSize(
                    document.sizeBytes,
                  ),
                ),
              ],
            ),
          ),
          if (storageError != null) ...[
            const SizedBox(height: AppDimensions.spaceMD),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppDimensions.spaceMD),
              decoration: BoxDecoration(
                color: AppColors.warningBgSubtle,
                borderRadius: AppDimensions.borderRadiusInput,
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.warning,
                    size: 20,
                  ),
                  const SizedBox(width: AppDimensions.spaceSM),
                  Expanded(
                    child: Text(
                      storageError!,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (onRetrySave != null)
                    TextButton(
                      key: retrySaveButtonKey,
                      onPressed: onRetrySave,
                      child: const Text('Réessayer'),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppDimensions.spaceMD),
          Row(
            children: [
              Expanded(
                child: _ResultActionButton(
                  key: openButtonKey,
                  label: 'Ouvrir',
                  icon: Icons.open_in_new_rounded,
                  isLoading: isOpening,
                  filled: true,
                  onPressed: onOpen,
                ),
              ),
              const SizedBox(width: AppDimensions.spaceSM),
              Expanded(
                child: _ResultActionButton(
                  key: shareButtonKey,
                  label: 'Partager',
                  icon: Icons.share_outlined,
                  isLoading: isSharing,
                  filled: false,
                  onPressed: onShare,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceXS),
          Align(
            alignment: Alignment.center,
            child: TextButton.icon(
              key: resetButtonKey,
              onPressed: onReset,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Générer un nouveau rapport'),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Composants internes ─────────────────────────────────────────────────────

enum _BadgeTone { neutral, success }

class _Badge extends StatelessWidget {
  const _Badge({required this.label, this.tone = _BadgeTone.neutral});

  final String label;
  final _BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final isSuccess = tone == _BadgeTone.success;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isSuccess ? AppColors.successBgSubtle : AppColors.infoBgSubtle,
        borderRadius: AppDimensions.borderRadiusPill,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: isSuccess ? AppColors.success : AppColors.info,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: AppDimensions.borderRadiusPill,
        border: Border.all(color: AppColors.borderLightSubtle),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _SelectableChip extends StatelessWidget {
  const _SelectableChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : AppColors.surfaceLightCard,
        borderRadius: AppDimensions.borderRadiusPill,
        child: InkWell(
          borderRadius: AppDimensions.borderRadiusPill,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 38),
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceMD,
              vertical: AppDimensions.spaceSM,
            ),
            decoration: BoxDecoration(
              borderRadius: AppDimensions.borderRadiusPill,
              border: Border.all(
                color: selected
                    ? AppColors.primary
                    : AppColors.borderLightSubtle,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: selected
                    ? AppColors.textOnDarkPrimary
                    : AppColors.textPrimary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    super.key,
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: '$label ${FinancialReportDateFormatter.shortDate(date)}',
      child: Material(
        color: AppColors.surfaceLightCard,
        borderRadius: AppDimensions.borderRadiusInput,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppDimensions.borderRadiusInput,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceMD,
              vertical: AppDimensions.spaceMD,
            ),
            decoration: BoxDecoration(
              borderRadius: AppDimensions.borderRadiusInput,
              border: Border.all(color: AppColors.borderLightSubtle),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppDimensions.spaceSM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        FinancialReportDateFormatter.shortDate(date),
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultActionButton extends StatelessWidget {
  const _ResultActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.isLoading,
    required this.filled,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool isLoading;
  final bool filled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final content = isLoading
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18),
              const SizedBox(width: AppDimensions.spaceSM),
              Text(label),
            ],
          );

    if (filled) {
      return ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnDarkPrimary,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.55),
          disabledForegroundColor: AppColors.textOnDarkSecondary,
          minimumSize: const Size(0, AppDimensions.minTouchTarget),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusInput,
          ),
        ),
        child: content,
      );
    }

    return OutlinedButton(
      onPressed: enabled ? onPressed : null,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size(0, AppDimensions.minTouchTarget),
        side: const BorderSide(color: AppColors.primary),
        shape: RoundedRectangleBorder(
          borderRadius: AppDimensions.borderRadiusInput,
        ),
      ),
      child: content,
    );
  }
}
