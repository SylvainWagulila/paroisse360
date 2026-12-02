import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/financial_report_model.dart';
import '../../domain/services/report_file_service.dart';
import '../providers/financial_report_providers.dart';
import '../widgets/financial_report_widgets.dart';

/// Écran Flutter du rapport financier PDF (Phase 10B).
///
/// Intègre uniquement l'endpoint réel de la Phase 10A :
/// `GET /api/v1/reports/financial/pdf`, protégé par
/// `reports.financial.export`.
class FinancialReportPage extends ConsumerStatefulWidget {
  const FinancialReportPage({super.key});

  static const Key backButtonKey = Key('report_back_button');
  static const Key generateButtonKey = Key('report_generate_button');
  static const Key startDateKey = Key('report_start_date');
  static const Key endDateKey = Key('report_end_date');
  static const Key includeDetailsKey = Key('report_include_details');
  static const Key forbiddenKey = Key('report_forbidden');

  @override
  ConsumerState<FinancialReportPage> createState() =>
      _FinancialReportPageState();
}

class _FinancialReportPageState extends ConsumerState<FinancialReportPage> {
  late DateTime _startDate;
  late DateTime _endDate;
  FinancialReportPeriodPreset? _selectedPreset;
  String? _currencyCode;
  bool _includeDetails = false;

  final GlobalKey _errorKey = GlobalKey();
  final GlobalKey _resultKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    final range = FinancialReportPeriodPreset.currentMonth.range(
      DateTime.now(),
    );
    _startDate = range.start;
    _endDate = range.end;
    _selectedPreset = FinancialReportPeriodPreset.currentMonth;
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.finances);
    }
  }

  void _clearServerErrors() {
    ref.read(financialReportControllerProvider.notifier).clearErrors();
  }

  void _selectPreset(FinancialReportPeriodPreset preset) {
    final range = preset.range(DateTime.now());
    setState(() {
      _selectedPreset = preset;
      _startDate = range.start;
      _endDate = range.end;
    });
    _clearServerErrors();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? _startDate
        : (_endDate.isBefore(_startDate) ? _startDate : _endDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: isStart ? 'Date de début' : 'Date de fin',
      cancelText: 'Annuler',
      confirmText: 'Valider',
    );

    if (picked == null || !mounted) return;

    setState(() {
      _selectedPreset = null;
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
    });
    _clearServerErrors();
  }

  Future<void> _generate() async {
    final request = FinancialReportRequest(
      startDate: _startDate,
      endDate: _endDate,
      currencyCode: _currencyCode,
      includeDetails: _includeDetails,
    );

    if (request.validationMessage != null) return;

    final success = await ref
        .read(financialReportControllerProvider.notifier)
        .generate(request);

    if (!mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    if (!mounted) return;

    final target = success
        ? _resultKey.currentContext
        : _errorKey.currentContext;
    if (target != null && target.mounted) {
      await Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        alignment: 0.08,
      );
    }
  }

  Future<void> _openDocument() async {
    final result = await ref
        .read(financialReportControllerProvider.notifier)
        .openDocument();
    _showActionFeedback(result);
  }

  Future<void> _shareDocument() async {
    final result = await ref
        .read(financialReportControllerProvider.notifier)
        .shareDocument();
    _showActionFeedback(result);
  }

  Future<void> _retrySave() async {
    final saved = await ref
        .read(financialReportControllerProvider.notifier)
        .retrySave();
    if (!mounted || saved) return;
    _showMessage(
      'L\'enregistrement du PDF a échoué. Réessayez.',
      isError: true,
    );
  }

  void _showActionFeedback(ReportFileActionResult? result) {
    if (result == null || result.message == null) return;
    _showMessage(result.message!, isError: result.isFailure);
  }

  void _showMessage(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: isError ? AppColors.error : AppColors.primaryDark,
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.info_outline_rounded,
                color: AppColors.textOnDarkPrimary,
                size: 20,
              ),
              const SizedBox(width: AppDimensions.spaceSM),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canExport = user?.hasPermission('reports.financial.export') ?? false;

    if (!canExport) {
      return _ReportAccessDeniedPage(onBack: _goBack);
    }

    final state = ref.watch(financialReportControllerProvider);
    final textTheme = Theme.of(context).textTheme;
    final periodError = FinancialReportRequest.validatePeriod(
      _startDate,
      _endDate,
    );
    final isGenerating = state.isGenerating;
    final generateLabel = isGenerating && state.document != null
        ? 'Enregistrement en cours…'
        : isGenerating
        ? 'Génération en cours…'
        : 'Générer le rapport PDF';
    final canGenerate = periodError == null && !state.isGenerating;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ── En-tête sombre ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spaceLG,
                  AppDimensions.spaceMD,
                  AppDimensions.spaceLG,
                  AppDimensions.spaceLG,
                ),
                child: Row(
                  children: [
                    IconButton(
                      key: FinancialReportPage.backButtonKey,
                      tooltip: 'Retour',
                      onPressed: _goBack,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surfaceGlass,
                        side: const BorderSide(color: AppColors.borderGlass),
                      ),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.textOnDarkPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spaceMD),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rapports',
                            style: textTheme.displayLarge?.copyWith(
                              fontSize: 24,
                              color: AppColors.textOnDarkPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceXS),
                          Text(
                            'Rapports financiers PDF',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textOnDarkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceGlass,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderGlass),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf_outlined,
                        color: AppColors.textOnDarkPrimary,
                        size: 21,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Feuille claire flottante ────────────────────────────────
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: AppColors.lightSheetGradient,
                    borderRadius: AppDimensions.borderRadiusSheet,
                    boxShadow: AppDimensions.floatingSheetShadow,
                  ),
                  child: ClipRRect(
                    borderRadius: AppDimensions.borderRadiusSheet,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        AppDimensions.spaceXL,
                        AppDimensions.spaceXL,
                        AppDimensions.spaceXL,
                        AppDimensions.space2XL,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const FinancialReportTypeCard(),
                          const SizedBox(height: AppDimensions.space2XL),

                          if (state.isForbidden)
                            _ReportForbiddenCard(
                              key: FinancialReportPage.forbiddenKey,
                            )
                          else ...[
                            FinancialReportPeriodSection(
                              startDate: _startDate,
                              endDate: _endDate,
                              selectedPreset: _selectedPreset,
                              onSelectPreset: _selectPreset,
                              onPickStartDate: () => _pickDate(isStart: true),
                              onPickEndDate: () => _pickDate(isStart: false),
                              startDateKey: FinancialReportPage.startDateKey,
                              endDateKey: FinancialReportPage.endDateKey,
                            ),
                            const SizedBox(height: AppDimensions.space2XL),
                            FinancialReportCurrencySelector(
                              selectedCode: _currencyCode,
                              onSelect: (code) {
                                setState(() => _currencyCode = code);
                                _clearServerErrors();
                              },
                            ),
                            const SizedBox(height: AppDimensions.space2XL),
                            FinancialReportDetailsOption(
                              value: _includeDetails,
                              switchKey: FinancialReportPage.includeDetailsKey,
                              onChanged: (value) {
                                setState(() => _includeDetails = value);
                                _clearServerErrors();
                              },
                            ),
                            const SizedBox(height: AppDimensions.spaceLG),
                            const _EmptyPeriodNote(),
                            const SizedBox(height: AppDimensions.spaceLG),

                            if (state.error != null || state.hasFieldErrors)
                              Container(
                                key: _errorKey,
                                margin: const EdgeInsets.only(
                                  bottom: AppDimensions.spaceLG,
                                ),
                                child: FinancialReportErrorCard(
                                  message: state.error ?? 'Les paramètres du rapport sont invalides.',
                                  details: state.validationMessages,
                                  onRetry: _generate,
                                  retryKey: const Key(
                                    'report_error_retry_button',
                                  ),
                                ),
                              ),

                            ParoisseReportGenerateButton(
                              key: FinancialReportPage.generateButtonKey,
                              label: generateLabel,
                              isLoading: isGenerating,
                              onPressed: canGenerate && !state.isForbidden
                                  ? _generate
                                  : null,
                            ),

                            if (state.document != null) ...[
                              const SizedBox(height: AppDimensions.spaceXL),
                              Container(
                                key: _resultKey,
                                child: FinancialReportResultCard(
                                  document: state.document!,
                                  savedFile: state.savedFile,
                                  storageError: state.storageError,
                                  isOpening: state.isOpening,
                                  isSharing: state.isSharing,
                                  onOpen: state.isOpening || state.isSharing
                                      ? null
                                      : _openDocument,
                                  onShare: state.isOpening || state.isSharing
                                      ? null
                                      : _shareDocument,
                                  onRetrySave: state.storageError != null
                                      ? _retrySave
                                      : null,
                                  onReset: () => ref
                                      .read(
                                        financialReportControllerProvider
                                            .notifier,
                                      )
                                      .reset(),
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bouton principal de génération, aligné sur le Design System.
class ParoisseReportGenerateButton extends StatelessWidget {
  const ParoisseReportGenerateButton({
    super.key,
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final enabled = onPressed != null && !isLoading;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1 : 0.65,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppColors.iridescentCtaGradient,
            borderRadius: AppDimensions.borderRadiusCard,
            boxShadow: AppDimensions.lightCardShadow,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: AppDimensions.borderRadiusCard,
              onTap: enabled ? onPressed : null,
              child: SizedBox(
                height: 54,
                width: double.infinity,
                child: Center(
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.primary,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.download_rounded,
                                size: 17,
                                color: AppColors.textOnDarkPrimary,
                              ),
                            ),
                            const SizedBox(width: AppDimensions.spaceMD),
                            Text(
                              label,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyPeriodNote extends StatelessWidget {
  const _EmptyPeriodNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spaceMD),
      decoration: BoxDecoration(
        color: AppColors.infoBgSubtle,
        borderRadius: AppDimensions.borderRadiusTooltip,
        border: Border.all(color: AppColors.info.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.info,
          ),
          const SizedBox(width: AppDimensions.spaceSM),
          Expanded(
            child: Text(
              'Si la période ne contient aucune opération, le backend produit '
              'quand même un PDF valide avec des totaux à 0,00 et une mention '
              'explicite d\'absence de données.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportForbiddenCard extends StatelessWidget {
  const _ReportForbiddenCard({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spaceXL),
      decoration: BoxDecoration(
        color: AppColors.errorBgSubtle,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            size: 44,
            color: AppColors.error,
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          Text(
            'Accès refusé',
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppDimensions.spaceSM),
          Text(
            'Votre compte ne dispose pas de la permission '
            'reports.financial.export. Contactez un administrateur.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportAccessDeniedPage extends StatelessWidget {
  const _ReportAccessDeniedPage({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.space2XL),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 56,
                    color: AppColors.textOnDarkSecondary,
                  ),
                  const SizedBox(height: AppDimensions.spaceLG),
                  Text(
                    'Accès non autorisé',
                    style: textTheme.titleLarge?.copyWith(
                      color: AppColors.textOnDarkPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceSM),
                  Text(
                    'Vous n\'avez pas la permission de générer les rapports '
                    'financiers PDF.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textOnDarkSecondary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceXL),
                  ElevatedButton.icon(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Retour aux finances'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
