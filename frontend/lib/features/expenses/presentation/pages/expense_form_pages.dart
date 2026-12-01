import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../shared/widgets/paroisse_success_screen.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/expense_model.dart';
import '../providers/expense_providers.dart';
import '../state/expense_state.dart';
import '../widgets/expense_event_picker_sheet.dart';
import '../widgets/expense_list_widgets.dart';

/// Formulaire de création d'une dépense paroissiale.
class ExpenseCreatePage extends ConsumerStatefulWidget {
  const ExpenseCreatePage({super.key});

  @override
  ConsumerState<ExpenseCreatePage> createState() => _ExpenseCreatePageState();
}

class _ExpenseCreatePageState extends ConsumerState<ExpenseCreatePage> {
  final _formKey = GlobalKey<FormState>();
  final _labelCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();

  int? _categoryId;
  String _currencyCode = 'USD';
  String _paymentMethod = ExpensePaymentMethod.cash;
  late DateTime _spentAt;
  ExpenseEvent? _selectedEvent;

  @override
  void initState() {
    super.initState();
    _spentAt = DateTime.now();
    final categories = ref.read(availableExpenseCategoriesProvider);
    if (categories.isNotEmpty) {
      _categoryId = categories.first.id;
    }
    final currencies = ref.read(availableExpenseCurrenciesProvider);
    if (currencies.isNotEmpty) {
      _currencyCode = currencies.first.code;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(expenseFormProvider.notifier).clearErrors();
    });
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _amountCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final formState = ref.read(expenseFormProvider);
    if (formState.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final normalizedAmount =
        ExpenseAmountFormatter.normalizeInput(_amountCtrl.text);
    if (normalizedAmount == null || _categoryId == null) {
      return;
    }

    final payload = <String, dynamic>{
      'label': _labelCtrl.text.trim(),
      'category_id': _categoryId,
      'amount': normalizedAmount,
      'currency_code': _currencyCode,
      'payment_method': _paymentMethod,
      'spent_at': _spentAt.toUtc().toIso8601String(),
      if (_selectedEvent != null) 'event_id': _selectedEvent!.id,
      if (_descriptionCtrl.text.trim().isNotEmpty)
        'description': _descriptionCtrl.text.trim(),
    };

    final created = await ref.read(expenseFormProvider.notifier).create(payload);
    if (!mounted || created == null) return;

    ref.read(expenseListProvider.notifier).refresh();

    context.go(
      AppRoutes.success,
      extra: ParoisseSuccessArgs(
        title: 'Dépense enregistrée avec succès !',
        message: 'La dépense ${created.reference} a été enregistrée.',
        icon: Icons.receipt_long_rounded,
        details: [
          ParoisseSuccessDetail(label: 'Référence', value: created.reference),
          ParoisseSuccessDetail(label: 'Libellé', value: created.label),
          ParoisseSuccessDetail(
            label: 'Catégorie',
            value: created.categoryName,
          ),
          ParoisseSuccessDetail(
            label: 'Montant',
            value: created.formattedAmount,
          ),
          ParoisseSuccessDetail(
            label: 'Mode de paiement',
            value: created.paymentMethodLabel,
          ),
        ],
        primaryActionLabel: 'Voir les détails',
        primaryActionIcon: Icons.visibility_outlined,
        onPrimaryAction: (ctx) => ctx.go(AppRoutes.expenseDetail(created.id)),
        secondaryActionLabel: 'Retour aux dépenses',
        secondaryActionIcon: Icons.list_alt_rounded,
        onSecondaryAction: (ctx) => ctx.go(AppRoutes.expenses),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canCreate = user?.hasPermission('expenses.create') ?? false;
    final canViewEvents = user?.hasPermission('events.view') ?? false;
    final formState = ref.watch(expenseFormProvider);
    final categories = ref.watch(availableExpenseCategoriesProvider);
    final currencies = ref.watch(availableExpenseCurrenciesProvider);

    if (!canCreate) {
      return _ForbiddenExpenseFormScaffold(
        title: 'Nouvelle dépense',
        message:
            'Vous n\'avez pas la permission d\'enregistrer une dépense.',
        onBack: () => context.go(AppRoutes.expenses),
      );
    }

    return _ExpenseFormScaffold(
      title: 'Nouvelle dépense',
      submitLabel: 'Enregistrer la dépense',
      formKey: _formKey,
      formState: formState,
      labelCtrl: _labelCtrl,
      amountCtrl: _amountCtrl,
      descriptionCtrl: _descriptionCtrl,
      categories: categories,
      currencies: currencies,
      categoryId: _categoryId,
      onCategoryChanged: (v) => setState(() => _categoryId = v),
      currencyCode: _currencyCode,
      onCurrencyChanged: (v) {
        if (v != null) setState(() => _currencyCode = v);
      },
      paymentMethod: _paymentMethod,
      onPaymentMethodChanged: (v) {
        if (v != null) setState(() => _paymentMethod = v);
      },
      spentAt: _spentAt,
      onSpentAtChanged: (v) => setState(() => _spentAt = v),
      selectedEvent: _selectedEvent,
      onPickEvent: canViewEvents
          ? () async {
              final picked = await ExpenseEventPickerSheet.show(
                context,
                selectedEventId: _selectedEvent?.id,
              );
              if (picked != null && mounted) {
                setState(() => _selectedEvent = picked);
              }
            }
          : null,
      onClearEvent: () => setState(() => _selectedEvent = null),
      canViewEvents: canViewEvents,
      onBack: () => context.go(AppRoutes.expenses),
      onSubmit: _submit,
    );
  }
}

/// Formulaire de modification d'une dépense active.
class ExpenseEditPage extends ConsumerStatefulWidget {
  const ExpenseEditPage({super.key, required this.expenseId});

  final int expenseId;

  @override
  ConsumerState<ExpenseEditPage> createState() => _ExpenseEditPageState();
}

class _ExpenseEditPageState extends ConsumerState<ExpenseEditPage> {
  final _formKey = GlobalKey<FormState>();
  final _labelCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();

  bool _initialized = false;
  int? _categoryId;
  ExpenseCategory? _existingCategory;
  ExpenseCurrency? _existingCurrency;
  String _currencyCode = 'USD';
  String _paymentMethod = ExpensePaymentMethod.cash;
  late DateTime _spentAt;
  ExpenseEvent? _selectedEvent;

  @override
  void initState() {
    super.initState();
    _spentAt = DateTime.now();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(expenseFormProvider.notifier).clearErrors();
    });
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _amountCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  void _populateFrom(ExpenseModel expense) {
    if (_initialized) return;
    _initialized = true;
    _labelCtrl.text = expense.label;
    _categoryId = expense.categoryId;
    _existingCategory = expense.category;
    _existingCurrency = expense.currency;
    _currencyCode = expense.currency?.code ?? 'USD';
    _paymentMethod = expense.paymentMethod;
    _spentAt = expense.spentAtDateTime ?? DateTime.now();
    _selectedEvent = expense.event;
    _amountCtrl.text = expense.amount;
    _descriptionCtrl.text = expense.description ?? '';
  }

  Future<void> _submit() async {
    final formState = ref.read(expenseFormProvider);
    if (formState.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final normalizedAmount =
        ExpenseAmountFormatter.normalizeInput(_amountCtrl.text);
    if (normalizedAmount == null || _categoryId == null) {
      return;
    }

    final payload = <String, dynamic>{
      'label': _labelCtrl.text.trim(),
      'category_id': _categoryId,
      'amount': normalizedAmount,
      'currency_code': _currencyCode,
      'payment_method': _paymentMethod,
      'spent_at': _spentAt.toUtc().toIso8601String(),
      'event_id': _selectedEvent?.id,
      'description': _descriptionCtrl.text.trim().isEmpty
          ? null
          : _descriptionCtrl.text.trim(),
    };

    final updated = await ref
        .read(expenseFormProvider.notifier)
        .update(widget.expenseId, payload);
    if (!mounted || updated == null) return;

    ref.read(expenseDetailProvider(widget.expenseId).notifier).update(updated);
    ref.read(expenseListProvider.notifier).replaceExpense(updated);

    context.go(
      AppRoutes.success,
      extra: ParoisseSuccessArgs(
        title: 'Modifications enregistrées !',
        message:
            'Les informations de la dépense ${updated.reference} ont été mises à jour.',
        icon: Icons.check_circle_outline_rounded,
        details: [
          ParoisseSuccessDetail(label: 'Référence', value: updated.reference),
          ParoisseSuccessDetail(label: 'Libellé', value: updated.label),
          ParoisseSuccessDetail(
            label: 'Catégorie',
            value: updated.categoryName,
          ),
          ParoisseSuccessDetail(
            label: 'Montant',
            value: updated.formattedAmount,
          ),
        ],
        primaryActionLabel: 'Voir les détails',
        primaryActionIcon: Icons.visibility_outlined,
        onPrimaryAction: (ctx) => ctx.go(AppRoutes.expenseDetail(updated.id)),
        secondaryActionLabel: 'Retour aux dépenses',
        secondaryActionIcon: Icons.list_alt_rounded,
        onSecondaryAction: (ctx) => ctx.go(AppRoutes.expenses),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canUpdate = user?.hasPermission('expenses.update') ?? false;
    final canViewEvents = user?.hasPermission('events.view') ?? false;
    final formState = ref.watch(expenseFormProvider);
    final baseCategories = ref.watch(availableExpenseCategoriesProvider);
    final baseCurrencies = ref.watch(availableExpenseCurrenciesProvider);

    if (!canUpdate) {
      return _ForbiddenExpenseFormScaffold(
        title: 'Modifier la dépense',
        message:
            'Vous n\'avez pas la permission de modifier cette dépense.',
        onBack: () => context.go(AppRoutes.expenseDetail(widget.expenseId)),
      );
    }

    final asyncExpense = ref.watch(expenseDetailProvider(widget.expenseId));

    return asyncExpense.when(
      loading: () => const Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppColors.screenBackgroundGradient,
          ),
          child: Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          ),
        ),
      ),
      error: (err, _) => _ForbiddenExpenseFormScaffold(
        title: 'Modifier la dépense',
        message: err is ApiException
            ? err.message
            : 'Impossible de charger cette dépense.',
        onBack: () => context.go(AppRoutes.expenseDetail(widget.expenseId)),
      ),
      data: (expense) {
        if (!expense.canBeModified) {
          return _ForbiddenExpenseFormScaffold(
            title: 'Modification impossible',
            message:
                'La dépense ${expense.reference} est annulée et ne peut plus être modifiée.',
            onBack: () => context.go(AppRoutes.expenseDetail(widget.expenseId)),
          );
        }

        _populateFrom(expense);

        final categories = [
          ...baseCategories,
          if (_existingCategory != null &&
              !baseCategories.any((c) => c.id == _existingCategory!.id))
            _existingCategory!,
        ];
        final currencies = [
          ...baseCurrencies,
          if (_existingCurrency != null &&
              !baseCurrencies.any((c) => c.code == _existingCurrency!.code))
            _existingCurrency!,
        ];

        return _ExpenseFormScaffold(
          title: 'Modifier la dépense',
          submitLabel: 'Enregistrer les modifications',
          formKey: _formKey,
          formState: formState,
          labelCtrl: _labelCtrl,
          amountCtrl: _amountCtrl,
          descriptionCtrl: _descriptionCtrl,
          categories: categories,
          currencies: currencies,
          categoryId: _categoryId,
          onCategoryChanged: (v) => setState(() => _categoryId = v),
          currencyCode: _currencyCode,
          onCurrencyChanged: (v) {
            if (v != null) setState(() => _currencyCode = v);
          },
          paymentMethod: _paymentMethod,
          onPaymentMethodChanged: (v) {
            if (v != null) setState(() => _paymentMethod = v);
          },
          spentAt: _spentAt,
          onSpentAtChanged: (v) => setState(() => _spentAt = v),
          selectedEvent: _selectedEvent,
          onPickEvent: canViewEvents
              ? () async {
                  final picked = await ExpenseEventPickerSheet.show(
                    context,
                    selectedEventId: _selectedEvent?.id,
                  );
                  if (picked != null && mounted) {
                    setState(() => _selectedEvent = picked);
                  }
                }
              : null,
          onClearEvent: () => setState(() => _selectedEvent = null),
          canViewEvents: canViewEvents,
          onBack: () => context.go(AppRoutes.expenseDetail(widget.expenseId)),
          onSubmit: _submit,
        );
      },
    );
  }
}

class _ExpenseFormScaffold extends StatelessWidget {
  const _ExpenseFormScaffold({
    required this.title,
    required this.submitLabel,
    required this.formKey,
    required this.formState,
    required this.labelCtrl,
    required this.amountCtrl,
    required this.descriptionCtrl,
    required this.categories,
    required this.currencies,
    required this.categoryId,
    required this.onCategoryChanged,
    required this.currencyCode,
    required this.onCurrencyChanged,
    required this.paymentMethod,
    required this.onPaymentMethodChanged,
    required this.spentAt,
    required this.onSpentAtChanged,
    required this.selectedEvent,
    required this.onPickEvent,
    required this.onClearEvent,
    required this.canViewEvents,
    required this.onBack,
    required this.onSubmit,
  });

  final String title;
  final String submitLabel;
  final GlobalKey<FormState> formKey;
  final ExpenseActionState formState;
  final TextEditingController labelCtrl;
  final TextEditingController amountCtrl;
  final TextEditingController descriptionCtrl;
  final List<ExpenseCategory> categories;
  final List<ExpenseCurrency> currencies;
  final int? categoryId;
  final ValueChanged<int?> onCategoryChanged;
  final String currencyCode;
  final ValueChanged<String?> onCurrencyChanged;
  final String paymentMethod;
  final ValueChanged<String?> onPaymentMethodChanged;
  final DateTime spentAt;
  final ValueChanged<DateTime> onSpentAtChanged;
  final ExpenseEvent? selectedEvent;
  final VoidCallback? onPickEvent;
  final VoidCallback onClearEvent;
  final bool canViewEvents;
  final VoidCallback onBack;
  final VoidCallback onSubmit;

  Future<void> _pickDateTime(BuildContext context) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: spentAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !context.mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(spentAt),
    );
    final time = pickedTime ?? TimeOfDay.fromDateTime(spentAt);
    onSpentAtChanged(
      DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        time.hour,
        time.minute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final labelError = formState.firstFieldError('label');
    final categoryError = formState.firstFieldError('category_id');
    final amountError = formState.firstFieldError('amount');
    final currencyError =
        formState.firstFieldError('currency_code') ??
        formState.firstFieldError('currency_id');
    final paymentError = formState.firstFieldError('payment_method');
    final dateError =
        formState.firstFieldError('spent_at') ??
        formState.firstFieldError('expense_date');
    final eventError = formState.firstFieldError('event_id');
    final descriptionError =
        formState.firstFieldError('description') ??
        formState.firstFieldError('notes');

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ── AppBar ────────────────────────────────────────────────────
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
                      onPressed: formState.isLoading ? null : onBack,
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
                      child: Text(
                        title,
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.textOnDarkPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Feuille claire ────────────────────────────────────────────
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: AppColors.lightSheetGradient,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppDimensions.radiusSheet),
                    ),
                    boxShadow: AppDimensions.floatingSheetShadow,
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.spaceXL,
                      AppDimensions.spaceXL,
                      AppDimensions.spaceXL,
                      AppDimensions.space2XL,
                    ),
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (formState.hasError) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(
                                AppDimensions.spaceMD,
                              ),
                              margin: const EdgeInsets.only(
                                bottom: AppDimensions.spaceLG,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.errorBgSubtle,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusInput,
                                ),
                                border: Border.all(
                                  color: AppColors.error.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: AppColors.error,
                                    size: 20,
                                  ),
                                  const SizedBox(width: AppDimensions.spaceSM),
                                  Expanded(
                                    child: Text(
                                      formState.error!,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.error,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          // ── Libellé ───────────────────────────────────────
                          _FieldLabel('Libellé de la dépense *'),
                          const SizedBox(height: AppDimensions.spaceXS),
                          TextFormField(
                            controller: labelCtrl,
                            maxLength: 180,
                            textInputAction: TextInputAction.next,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: _inputDecoration(
                              hint: 'Ex. Facture électricité SNEL',
                              errorText: labelError,
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Le libellé de la dépense est requis.';
                              }
                              if (v.trim().length > 180) {
                                return 'Le libellé ne peut pas dépasser 180 caractères.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppDimensions.spaceLG),

                          // ── Catégorie ─────────────────────────────────────
                          _FieldLabel('Catégorie *'),
                          const SizedBox(height: AppDimensions.spaceXS),
                          DropdownButtonFormField<int>(
                            initialValue: categoryId,
                            decoration: _inputDecoration(
                              hint: 'Sélectionner une catégorie',
                              errorText: categoryError,
                            ),
                            items: [
                              for (final cat in categories)
                                DropdownMenuItem<int>(
                                  value: cat.id,
                                  child: Text(cat.name),
                                ),
                            ],
                            onChanged: onCategoryChanged,
                            validator: (v) => v == null
                                ? 'La catégorie est requise.'
                                : null,
                          ),
                          const SizedBox(height: AppDimensions.spaceLG),

                          // ── Montant & Devise ──────────────────────────────
                          _FieldLabel('Montant et devise *'),
                          const SizedBox(height: AppDimensions.spaceXS),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: TextFormField(
                                  controller: amountCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  style: textTheme.titleMedium?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                  decoration: _inputDecoration(
                                    hint: 'Ex. 150.00',
                                    errorText: amountError,
                                  ),
                                  validator:
                                      ExpenseAmountFormatter.validateInput,
                                ),
                              ),
                              const SizedBox(width: AppDimensions.spaceMD),
                              Expanded(
                                flex: 2,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceLightCard,
                                    borderRadius: BorderRadius.circular(
                                      AppDimensions.radiusInput,
                                    ),
                                    border: Border.all(
                                      color: currencyError != null
                                          ? AppColors.error
                                          : AppColors.borderLightSubtle,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      for (final cur in currencies)
                                        Expanded(
                                          child: GestureDetector(
                                            onTap: () =>
                                                onCurrencyChanged(cur.code),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 12,
                                                  ),
                                              decoration: BoxDecoration(
                                                color:
                                                    currencyCode == cur.code
                                                    ? AppColors.primary
                                                    : Colors.transparent,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                cur.code,
                                                textAlign: TextAlign.center,
                                                style: textTheme.labelMedium
                                                    ?.copyWith(
                                                      color:
                                                          currencyCode ==
                                                              cur.code
                                                          ? AppColors
                                                                .textOnDarkPrimary
                                                          : AppColors
                                                                .textPrimary,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (currencyError != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              currencyError,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppDimensions.spaceLG),

                          // ── Mode de paiement ──────────────────────────────
                          _FieldLabel('Mode de paiement *'),
                          const SizedBox(height: AppDimensions.spaceXS),
                          Wrap(
                            spacing: AppDimensions.spaceSM,
                            runSpacing: AppDimensions.spaceSM,
                            children: [
                              for (final method in ExpensePaymentMethod.all)
                                ChoiceChip(
                                  label: Text(
                                    ExpensePaymentMethod.labelOf(method),
                                  ),
                                  selected: paymentMethod == method,
                                  onSelected: (_) =>
                                      onPaymentMethodChanged(method),
                                  selectedColor: AppColors.primary,
                                  labelStyle: textTheme.bodySmall?.copyWith(
                                    color: paymentMethod == method
                                        ? AppColors.textOnDarkPrimary
                                        : AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  backgroundColor: AppColors.surfaceLightCard,
                                  side: BorderSide(
                                    color: paymentMethod == method
                                        ? AppColors.primary
                                        : AppColors.borderLightSubtle,
                                  ),
                                ),
                            ],
                          ),
                          if (paymentError != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              paymentError,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppDimensions.spaceLG),

                          // ── Date et heure ─────────────────────────────────
                          _FieldLabel('Date de dépense *'),
                          const SizedBox(height: AppDimensions.spaceXS),
                          _PickerCard(
                            icon: Icons.calendar_today_outlined,
                            title: ExpenseDateFormatter.formatDateTime(spentAt),
                            onTap: () => _pickDateTime(context),
                            errorText: dateError,
                          ),
                          const SizedBox(height: AppDimensions.spaceLG),

                          // ── Événement associé (facultatif) ────────────────
                          if (canViewEvents || selectedEvent != null) ...[
                            _FieldLabel('Événement lié (facultatif)'),
                            const SizedBox(height: AppDimensions.spaceXS),
                            _PickerCard(
                              icon: Icons.event_available_outlined,
                              title:
                                  selectedEvent?.title ?? 'Aucun événement lié',
                              isPlaceholder: selectedEvent == null,
                              onTap: onPickEvent,
                              onClear: selectedEvent != null
                                  ? onClearEvent
                                  : null,
                              errorText: eventError,
                            ),
                            const SizedBox(height: AppDimensions.spaceLG),
                          ],

                          // ── Description / motif ───────────────────────────
                          _FieldLabel('Description / motif (facultatif)'),
                          const SizedBox(height: AppDimensions.spaceXS),
                          TextFormField(
                            controller: descriptionCtrl,
                            maxLines: 3,
                            maxLength: 5000,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                            decoration: _inputDecoration(
                              hint:
                                  'Détails, justificatif ou précision sur la dépense…',
                              errorText: descriptionError,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.space2XL),

                          // ── Bouton de soumission ──────────────────────────
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: formState.isLoading ? null : onSubmit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.textOnDarkPrimary,
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppDimensions.spaceMD + 2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppDimensions.borderRadiusPill,
                                ),
                              ),
                              child: formState.isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: AppColors.textOnDarkPrimary,
                                      ),
                                    )
                                  : Text(
                                      submitLabel,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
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

  InputDecoration _inputDecoration({required String hint, String? errorText}) {
    return InputDecoration(
      hintText: hint,
      errorText: errorText,
      filled: true,
      fillColor: AppColors.surfaceLightCard,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceLG,
        vertical: AppDimensions.spaceMD,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusInput),
        borderSide: const BorderSide(color: AppColors.borderLightSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusInput),
        borderSide: const BorderSide(color: AppColors.borderLightSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusInput),
        borderSide: const BorderSide(color: AppColors.borderFocus, width: 1.5),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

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

class _PickerCard extends StatelessWidget {
  const _PickerCard({
    required this.icon,
    required this.title,
    this.isPlaceholder = false,
    this.onTap,
    this.onClear,
    this.errorText,
  });

  final IconData icon;
  final String title;
  final bool isPlaceholder;
  final VoidCallback? onTap;
  final VoidCallback? onClear;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceLG,
              vertical: AppDimensions.spaceMD,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceLightCard,
              borderRadius: BorderRadius.circular(AppDimensions.radiusInput),
              border: Border.all(
                color: errorText != null
                    ? AppColors.error
                    : AppColors.borderLightSubtle,
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.textSecondary),
                const SizedBox(width: AppDimensions.spaceMD),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: isPlaceholder
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                      fontWeight:
                          isPlaceholder ? FontWeight.w400 : FontWeight.w600,
                    ),
                  ),
                ),
                if (onClear != null)
                  IconButton(
                    onPressed: onClear,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  )
                else if (onTap != null)
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: textTheme.bodySmall?.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}

class _ForbiddenExpenseFormScaffold extends StatelessWidget {
  const _ForbiddenExpenseFormScaffold({
    required this.title,
    required this.message,
    required this.onBack,
  });

  final String title;
  final String message;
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
                    size: 52,
                    color: AppColors.textOnDarkSecondary,
                  ),
                  const SizedBox(height: AppDimensions.spaceLG),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge?.copyWith(
                      color: AppColors.textOnDarkPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceSM),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textOnDarkSecondary,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceXL),
                  ElevatedButton.icon(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Retour'),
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

