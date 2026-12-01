import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/expense_model.dart';
import 'expense_list_widgets.dart';

/// Feuille de filtres et de tri pour la liste des dépenses.
///
/// Propose uniquement les paramètres réellement supportés par
/// `ListExpensesRequest` : `status`, `category_id`, `currency_code`,
/// `payment_method`, `start_date`, `end_date`, `sort_by` et `sort_order`.
class ExpenseFilterSheet extends StatefulWidget {
  const ExpenseFilterSheet({
    super.key,
    required this.currentParams,
    this.categories = ExpenseCategory.seededDefaults,
    this.currencies = ExpenseCurrency.seededDefaults,
  });

  final ExpenseListParams currentParams;
  final List<ExpenseCategory> categories;
  final List<ExpenseCurrency> currencies;

  static Future<ExpenseListParams?> show(
    BuildContext context,
    ExpenseListParams currentParams, {
    List<ExpenseCategory> categories = ExpenseCategory.seededDefaults,
    List<ExpenseCurrency> currencies = ExpenseCurrency.seededDefaults,
  }) {
    return showModalBottomSheet<ExpenseListParams>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ExpenseFilterSheet(
        currentParams: currentParams,
        categories: categories,
        currencies: currencies,
      ),
    );
  }

  @override
  State<ExpenseFilterSheet> createState() => _ExpenseFilterSheetState();
}

class _ExpenseFilterSheetState extends State<ExpenseFilterSheet> {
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
            ? ExpenseDateFormatter.formatApiDate(_startDate!)
            : null,
        clearStartDate: _startDate == null,
        endDate: _endDate != null
            ? ExpenseDateFormatter.formatApiDate(_endDate!)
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
      ExpenseListParams(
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
            const SizedBox(height: AppDimensions.spaceLG),

            // ── Statut ──────────────────────────────────────────────────────
            _SectionLabel('Statut'),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                _FilterChip(
                  label: 'Toutes',
                  selected: _status == null,
                  onTap: () => setState(() => _status = null),
                ),
                for (final st in ExpenseStatus.all)
                  _FilterChip(
                    label: ExpenseStatus.labelOf(st),
                    selected: _status == st,
                    onTap: () => setState(() => _status = st),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceLG),

            // ── Devise ──────────────────────────────────────────────────────
            _SectionLabel('Devise'),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                _FilterChip(
                  label: 'Toutes',
                  selected: _currencyCode == null,
                  onTap: () => setState(() => _currencyCode = null),
                ),
                for (final cur in widget.currencies)
                  _FilterChip(
                    label: cur.code,
                    selected: _currencyCode == cur.code,
                    onTap: () => setState(() => _currencyCode = cur.code),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceLG),

            // ── Catégorie ───────────────────────────────────────────────────
            _SectionLabel('Catégorie'),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                _FilterChip(
                  label: 'Toutes',
                  selected: _categoryId == null,
                  onTap: () => setState(() => _categoryId = null),
                ),
                for (final cat in widget.categories)
                  _FilterChip(
                    label: cat.name,
                    selected: _categoryId == cat.id,
                    onTap: () => setState(() => _categoryId = cat.id),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceLG),

            // ── Mode de paiement ────────────────────────────────────────────
            _SectionLabel('Mode de paiement'),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                _FilterChip(
                  label: 'Tous',
                  selected: _paymentMethod == null,
                  onTap: () => setState(() => _paymentMethod = null),
                ),
                for (final method in ExpensePaymentMethod.all)
                  _FilterChip(
                    label: ExpensePaymentMethod.labelOf(method),
                    selected: _paymentMethod == method,
                    onTap: () => setState(() => _paymentMethod = method),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceLG),

            // ── Période ─────────────────────────────────────────────────────
            _SectionLabel('Période'),
            const SizedBox(height: AppDimensions.spaceSM),
            Row(
              children: [
                Expanded(
                  child: _DatePickTile(
                    label: 'Du',
                    value: _startDate != null
                        ? ExpenseDateFormatter.formatDate(_startDate!)
                        : 'Non définie',
                    hasValue: _startDate != null,
                    onTap: () => _pickDate(isStart: true),
                    onClear: _startDate != null
                        ? () => setState(() {
                            _startDate = null;
                            _dateError = null;
                          })
                        : null,
                  ),
                ),
                const SizedBox(width: AppDimensions.spaceMD),
                Expanded(
                  child: _DatePickTile(
                    label: 'Au',
                    value: _endDate != null
                        ? ExpenseDateFormatter.formatDate(_endDate!)
                        : 'Non définie',
                    hasValue: _endDate != null,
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

            // ── Tri ─────────────────────────────────────────────────────────
            _SectionLabel('Trier par'),
            const SizedBox(height: AppDimensions.spaceSM),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                _FilterChip(
                  label: 'Date de dépense',
                  selected: _sortBy == 'spent_at',
                  onTap: () => setState(() => _sortBy = 'spent_at'),
                ),
                _FilterChip(
                  label: 'Montant',
                  selected: _sortBy == 'amount',
                  onTap: () => setState(() => _sortBy = 'amount'),
                ),
                _FilterChip(
                  label: 'Libellé',
                  selected: _sortBy == 'label',
                  onTap: () => setState(() => _sortBy = 'label'),
                ),
                _FilterChip(
                  label: 'Référence',
                  selected: _sortBy == 'reference',
                  onTap: () => setState(() => _sortBy = 'reference'),
                ),
                _FilterChip(
                  label: 'Création',
                  selected: _sortBy == 'created_at',
                  onTap: () => setState(() => _sortBy = 'created_at'),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceMD),
            Row(
              children: [
                Expanded(
                  child: _FilterChip(
                    label: 'Décroissant',
                    selected: _sortOrder == 'desc',
                    onTap: () => setState(() => _sortOrder = 'desc'),
                  ),
                ),
                const SizedBox(width: AppDimensions.spaceSM),
                Expanded(
                  child: _FilterChip(
                    label: 'Croissant',
                    selected: _sortOrder == 'asc',
                    onTap: () => setState(() => _sortOrder = 'asc'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.space2XL),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _apply,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnDarkPrimary,
                  padding: const EdgeInsets.symmetric(
                    vertical: AppDimensions.spaceMD,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusPill,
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceMD,
          vertical: AppDimensions.spaceSM,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceLightCard,
          borderRadius: AppDimensions.borderRadiusPill,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.borderLightSubtle,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: selected
                ? AppColors.textOnDarkPrimary
                : AppColors.textPrimary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _DatePickTile extends StatelessWidget {
  const _DatePickTile({
    required this.label,
    required this.value,
    required this.hasValue,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final bool hasValue;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceMD,
          vertical: AppDimensions.spaceSM,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceLightCard,
          borderRadius: BorderRadius.circular(AppDimensions.radiusInput),
          border: Border.all(
            color: hasValue ? AppColors.primary : AppColors.borderLightSubtle,
          ),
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
                    style: textTheme.bodySmall?.copyWith(
                      color: hasValue
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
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
                  color: AppColors.textSecondary,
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

