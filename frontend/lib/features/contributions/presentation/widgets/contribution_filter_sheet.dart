import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/contribution_model.dart';
import 'contribution_list_widgets.dart';

/// Feuille de filtres et de tri pour la liste des contributions.
///
/// Propose uniquement les paramètres réellement supportés par
/// `ListContributionsRequest` : `status`, `category_id`, `currency_code`,
/// `payment_method`, `start_date`, `end_date`, `sort_by` et `sort_order`.
class ContributionFilterSheet extends StatefulWidget {
  const ContributionFilterSheet({
    super.key,
    required this.currentParams,
  });

  final ContributionListParams currentParams;

  static Future<ContributionListParams?> show(
    BuildContext context,
    ContributionListParams currentParams,
  ) {
    return showModalBottomSheet<ContributionListParams>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ContributionFilterSheet(currentParams: currentParams),
    );
  }

  @override
  State<ContributionFilterSheet> createState() =>
      _ContributionFilterSheetState();
}

class _ContributionFilterSheetState extends State<ContributionFilterSheet> {
  String? _status;
  int? _categoryId;
  String? _currencyCode;
  String? _paymentMethod;
  DateTime? _startDate;
  DateTime? _endDate;
  late String _sortBy;
  late String _sortOrder;
  String? _dateError;

  @override
  void initState() {
    super.initState();
    _status = widget.currentParams.status;
    _categoryId = widget.currentParams.categoryId;
    _currencyCode = widget.currentParams.currencyCode;
    _paymentMethod = widget.currentParams.paymentMethod;
    _startDate = widget.currentParams.startDate != null
        ? DateTime.tryParse(widget.currentParams.startDate!)
        : null;
    _endDate = widget.currentParams.endDate != null
        ? DateTime.tryParse(widget.currentParams.endDate!)
        : null;
    _sortBy = widget.currentParams.sortBy;
    _sortOrder = widget.currentParams.sortOrder;
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? (_startDate ?? DateTime.now())
        : (_endDate ?? _startDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _dateError = null;
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  void _apply() {
    if (_startDate != null &&
        _endDate != null &&
        _endDate!.isBefore(_startDate!)) {
      setState(() {
        _dateError =
            'La date de fin doit être postérieure ou égale à la date de début.';
      });
      return;
    }

    Navigator.of(context).pop(
      widget.currentParams.copyWith(
        status: _status,
        clearStatus: _status == null,
        categoryId: _categoryId,
        clearCategoryId: _categoryId == null,
        currencyCode: _currencyCode,
        clearCurrencyCode: _currencyCode == null,
        paymentMethod: _paymentMethod,
        clearPaymentMethod: _paymentMethod == null,
        startDate: _startDate != null
            ? ContributionDateFormatter.formatApiDate(_startDate!)
            : null,
        clearStartDate: _startDate == null,
        endDate: _endDate != null
            ? ContributionDateFormatter.formatApiDate(_endDate!)
            : null,
        clearEndDate: _endDate == null,
        sortBy: _sortBy,
        sortOrder: _sortOrder,
        page: 1,
      ),
    );
  }

  void _reset() {
    Navigator.of(context).pop(
      ContributionListParams(
        search: widget.currentParams.search,
        perPage: widget.currentParams.perPage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusSheet),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimensions.spaceXL,
        AppDimensions.spaceMD,
        AppDimensions.spaceXL,
        AppDimensions.spaceXL + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.dividerLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Filtrer et trier',
                    style: textTheme.titleLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _reset,
                  child: const Text('Réinitialiser'),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceMD),

            // ── Statut ────────────────────────────────────────────────────
            Text(
              'Statut',
              style: textTheme.labelLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                ChoiceChip(
                  label: const Text('Tous'),
                  selected: _status == null,
                  onSelected: (_) => setState(() => _status = null),
                ),
                for (final status in ContributionStatus.all)
                  ChoiceChip(
                    label: Text(ContributionStatus.labelOf(status)),
                    selected: _status == status,
                    onSelected: (_) => setState(() => _status = status),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceLG),

            // ── Catégorie ─────────────────────────────────────────────────
            Text(
              'Catégorie',
              style: textTheme.labelLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                ChoiceChip(
                  label: const Text('Toutes'),
                  selected: _categoryId == null,
                  onSelected: (_) => setState(() => _categoryId = null),
                ),
                for (final cat in ContributionCategory.seededDefaults)
                  ChoiceChip(
                    label: Text(cat.name),
                    selected: _categoryId == cat.id,
                    onSelected: (_) => setState(() => _categoryId = cat.id),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceLG),

            // ── Devise ────────────────────────────────────────────────────
            Text(
              'Devise',
              style: textTheme.labelLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                ChoiceChip(
                  label: const Text('Toutes'),
                  selected: _currencyCode == null,
                  onSelected: (_) => setState(() => _currencyCode = null),
                ),
                for (final currency in ContributionCurrency.seededDefaults)
                  ChoiceChip(
                    label: Text(currency.code),
                    selected: _currencyCode == currency.code,
                    onSelected: (_) =>
                        setState(() => _currencyCode = currency.code),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceLG),

            // ── Mode de réception ─────────────────────────────────────────
            Text(
              'Mode de réception',
              style: textTheme.labelLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                ChoiceChip(
                  label: const Text('Tous'),
                  selected: _paymentMethod == null,
                  onSelected: (_) => setState(() => _paymentMethod = null),
                ),
                for (final method in ContributionPaymentMethod.all)
                  ChoiceChip(
                    label: Text(ContributionPaymentMethod.labelOf(method)),
                    selected: _paymentMethod == method,
                    onSelected: (_) => setState(() => _paymentMethod = method),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceLG),

            // ── Période ───────────────────────────────────────────────────
            Text(
              'Période',
              style: textTheme.labelLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Row(
              children: [
                Expanded(
                  child: _DateButton(
                    label: 'Du',
                    value: _startDate != null
                        ? ContributionDateFormatter.formatDate(_startDate!)
                        : 'Non défini',
                    onTap: () => _pickDate(isStart: true),
                    onClear: _startDate != null
                        ? () => setState(() {
                              _startDate = null;
                              _dateError = null;
                            })
                        : null,
                  ),
                ),
                const SizedBox(width: AppDimensions.spaceSM),
                Expanded(
                  child: _DateButton(
                    label: 'Au',
                    value: _endDate != null
                        ? ContributionDateFormatter.formatDate(_endDate!)
                        : 'Non défini',
                    onTap: () => _pickDate(isStart: false),
                    onClear: _endDate != null
                        ? () => setState(() {
                              _endDate = null;
                              _dateError = null;
                            })
                        : null,
                  ),
                ),
              ],
            ),
            if (_dateError != null) ...[
              const SizedBox(height: AppDimensions.spaceXS),
              Text(
                _dateError!,
                style: textTheme.bodySmall?.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: AppDimensions.spaceLG),

            // ── Tri ───────────────────────────────────────────────────────
            Text(
              'Trier par',
              style: textTheme.labelLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                ChoiceChip(
                  label: const Text('Date'),
                  selected: _sortBy == 'contributed_at',
                  onSelected: (_) => setState(() => _sortBy = 'contributed_at'),
                ),
                ChoiceChip(
                  label: const Text('Montant'),
                  selected: _sortBy == 'amount',
                  onSelected: (_) => setState(() => _sortBy = 'amount'),
                ),
                ChoiceChip(
                  label: const Text('Référence'),
                  selected: _sortBy == 'reference',
                  onSelected: (_) => setState(() => _sortBy = 'reference'),
                ),
                ChoiceChip(
                  label: const Text('Statut'),
                  selected: _sortBy == 'status',
                  onSelected: (_) => setState(() => _sortBy = 'status'),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Décroissant'),
                  selected: _sortOrder == 'desc',
                  onSelected: (_) => setState(() => _sortOrder = 'desc'),
                ),
                const SizedBox(width: AppDimensions.spaceSM),
                ChoiceChip(
                  label: const Text('Croissant'),
                  selected: _sortOrder == 'asc',
                  onSelected: (_) => setState(() => _sortOrder = 'asc'),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceXL),

            // ── Appliquer ─────────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: AppDimensions.buttonHeight,
              child: ElevatedButton(
                onPressed: _apply,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnDarkPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusCard,
                  ),
                ),
                child: const Text(
                  'Appliquer les filtres',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: AppDimensions.borderRadiusInput,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceMD,
          vertical: AppDimensions.spaceSM,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceLightCard,
          borderRadius: AppDimensions.borderRadiusInput,
          border: Border.all(color: AppColors.borderLightSubtle),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: const Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppColors.textMuted,
                ),
              )
            else
              const Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: AppColors.textSecondary,
              ),
          ],
        ),
      ),
    );
  }
}

