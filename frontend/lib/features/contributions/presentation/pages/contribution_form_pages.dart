import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../shared/widgets/paroisse_success_screen.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/contribution_model.dart';
import '../providers/contribution_providers.dart';
import '../state/contribution_state.dart';
import '../widgets/contribution_list_widgets.dart';
import '../widgets/contribution_picker_sheets.dart';

/// Formulaire de création d'une contribution paroissiale.
class ContributionCreatePage extends ConsumerStatefulWidget {
  const ContributionCreatePage({super.key});

  @override
  ConsumerState<ContributionCreatePage> createState() =>
      _ContributionCreatePageState();
}

class _ContributionCreatePageState
    extends ConsumerState<ContributionCreatePage> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  int? _categoryId = ContributionCategory.seededDefaults.first.id;
  String _currencyCode = 'USD';
  String _paymentMethod = ContributionPaymentMethod.cash;
  late DateTime _contributedAt;
  ContributionMember? _selectedMember;
  ContributionEvent? _selectedEvent;

  @override
  void initState() {
    super.initState();
    _contributedAt = DateTime.now();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(contributionFormProvider.notifier).clearErrors();
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final formState = ref.read(contributionFormProvider);
    if (formState.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final normalizedAmount =
        ContributionAmountFormatter.normalizeInput(_amountCtrl.text);
    if (normalizedAmount == null || _categoryId == null) {
      return;
    }

    final payload = <String, dynamic>{
      'category_id': _categoryId,
      'amount': normalizedAmount,
      'currency_code': _currencyCode,
      'payment_method': _paymentMethod,
      'contributed_at': _contributedAt.toUtc().toIso8601String(),
      if (_selectedMember != null) 'member_id': _selectedMember!.id,
      if (_selectedEvent != null) 'event_id': _selectedEvent!.id,
      if (_notesCtrl.text.trim().isNotEmpty) 'notes': _notesCtrl.text.trim(),
    };

    final created =
        await ref.read(contributionFormProvider.notifier).create(payload);
    if (!mounted || created == null) return;

    ref.read(contributionListProvider.notifier).refresh();

    context.go(
      AppRoutes.success,
      extra: ParoisseSuccessArgs(
        title: 'Contribution enregistrée avec succès !',
        message:
            'La contribution ${created.reference} a été enregistrée.',
        icon: Icons.volunteer_activism_rounded,
        details: [
          ParoisseSuccessDetail(label: 'Référence', value: created.reference),
          ParoisseSuccessDetail(
            label: 'Catégorie',
            value: created.categoryName,
          ),
          ParoisseSuccessDetail(
            label: 'Montant',
            value: created.formattedAmount,
          ),
          ParoisseSuccessDetail(
            label: 'Fidèle',
            value: created.memberDisplayName,
          ),
          ParoisseSuccessDetail(
            label: 'Mode de réception',
            value: created.paymentMethodLabel,
          ),
        ],
        primaryActionLabel: 'Voir les détails',
        primaryActionIcon: Icons.visibility_outlined,
        onPrimaryAction: (ctx) =>
            ctx.go(AppRoutes.contributionDetail(created.id)),
        secondaryActionLabel: 'Retour aux contributions',
        secondaryActionIcon: Icons.list_alt_rounded,
        onSecondaryAction: (ctx) => ctx.go(AppRoutes.contributions),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canCreate = user?.hasPermission('contributions.create') ?? false;
    final canViewMembers = user?.hasPermission('members.view') ?? false;
    final canViewEvents = user?.hasPermission('events.view') ?? false;
    final formState = ref.watch(contributionFormProvider);

    if (!canCreate) {
      return _ForbiddenContributionFormScaffold(
        title: 'Nouvelle contribution',
        message:
            'Vous n\'avez pas la permission d\'enregistrer une contribution.',
        onBack: () => context.go(AppRoutes.contributions),
      );
    }

    return _ContributionFormScaffold(
      title: 'Nouvelle contribution',
      submitLabel: 'Enregistrer la contribution',
      formKey: _formKey,
      formState: formState,
      amountCtrl: _amountCtrl,
      notesCtrl: _notesCtrl,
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
      contributedAt: _contributedAt,
      onContributedAtChanged: (v) => setState(() => _contributedAt = v),
      selectedMember: _selectedMember,
      onPickMember: canViewMembers
          ? () async {
              final picked = await ContributionMemberPickerSheet.show(
                context,
                selectedMemberId: _selectedMember?.id,
              );
              if (picked != null && mounted) {
                setState(() => _selectedMember = picked);
              }
            }
          : null,
      onClearMember: () => setState(() => _selectedMember = null),
      canViewMembers: canViewMembers,
      selectedEvent: _selectedEvent,
      onPickEvent: canViewEvents
          ? () async {
              final picked = await ContributionEventPickerSheet.show(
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
      onBack: () => context.go(AppRoutes.contributions),
      onSubmit: _submit,
    );
  }
}

/// Formulaire de modification d'une contribution active.
class ContributionEditPage extends ConsumerStatefulWidget {
  const ContributionEditPage({super.key, required this.contributionId});

  final int contributionId;

  @override
  ConsumerState<ContributionEditPage> createState() =>
      _ContributionEditPageState();
}

class _ContributionEditPageState extends ConsumerState<ContributionEditPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  bool _initialized = false;
  int? _categoryId;
  ContributionCategory? _existingCategory;
  String _currencyCode = 'USD';
  String _paymentMethod = ContributionPaymentMethod.cash;
  late DateTime _contributedAt;
  ContributionMember? _selectedMember;
  ContributionEvent? _selectedEvent;

  @override
  void initState() {
    super.initState();
    _contributedAt = DateTime.now();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(contributionFormProvider.notifier).clearErrors();
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _populateFrom(ContributionModel contribution) {
    if (_initialized) return;
    _initialized = true;
    _categoryId = contribution.categoryId;
    _existingCategory = contribution.category;
    _currencyCode = contribution.currency?.code ?? 'USD';
    _paymentMethod = contribution.paymentMethod;
    _contributedAt = contribution.contributedAtDateTime ?? DateTime.now();
    _selectedMember = contribution.member;
    _selectedEvent = contribution.event;
    _amountCtrl.text = contribution.amount;
    _notesCtrl.text = contribution.notes ?? '';
  }

  Future<void> _submit() async {
    final formState = ref.read(contributionFormProvider);
    if (formState.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final normalizedAmount =
        ContributionAmountFormatter.normalizeInput(_amountCtrl.text);
    if (normalizedAmount == null || _categoryId == null) {
      return;
    }

    final payload = <String, dynamic>{
      'category_id': _categoryId,
      'amount': normalizedAmount,
      'currency_code': _currencyCode,
      'payment_method': _paymentMethod,
      'contributed_at': _contributedAt.toUtc().toIso8601String(),
      'member_id': _selectedMember?.id,
      'event_id': _selectedEvent?.id,
      'notes': _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    };

    final updated = await ref
        .read(contributionFormProvider.notifier)
        .update(widget.contributionId, payload);
    if (!mounted || updated == null) return;

    ref
        .read(contributionDetailProvider(widget.contributionId).notifier)
        .update(updated);
    ref.read(contributionListProvider.notifier).replaceContribution(updated);

    context.go(
      AppRoutes.success,
      extra: ParoisseSuccessArgs(
        title: 'Modifications enregistrées !',
        message:
            'Les informations de la contribution ${updated.reference} ont été mises à jour.',
        icon: Icons.check_circle_outline_rounded,
        details: [
          ParoisseSuccessDetail(label: 'Référence', value: updated.reference),
          ParoisseSuccessDetail(
            label: 'Catégorie',
            value: updated.categoryName,
          ),
          ParoisseSuccessDetail(
            label: 'Montant',
            value: updated.formattedAmount,
          ),
          ParoisseSuccessDetail(
            label: 'Fidèle',
            value: updated.memberDisplayName,
          ),
        ],
        primaryActionLabel: 'Voir les détails',
        primaryActionIcon: Icons.visibility_outlined,
        onPrimaryAction: (ctx) =>
            ctx.go(AppRoutes.contributionDetail(updated.id)),
        secondaryActionLabel: 'Retour aux contributions',
        secondaryActionIcon: Icons.list_alt_rounded,
        onSecondaryAction: (ctx) => ctx.go(AppRoutes.contributions),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canUpdate = user?.hasPermission('contributions.update') ?? false;
    final canViewMembers = user?.hasPermission('members.view') ?? false;
    final canViewEvents = user?.hasPermission('events.view') ?? false;
    final formState = ref.watch(contributionFormProvider);

    if (!canUpdate) {
      return _ForbiddenContributionFormScaffold(
        title: 'Modifier la contribution',
        message:
            'Vous n\'avez pas la permission de modifier cette contribution.',
        onBack: () =>
            context.go(AppRoutes.contributionDetail(widget.contributionId)),
      );
    }

    final asyncContribution =
        ref.watch(contributionDetailProvider(widget.contributionId));

    return asyncContribution.when(
      loading: () => Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: AppColors.screenBackgroundGradient,
          ),
          child: const Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          ),
        ),
      ),
      error: (err, _) => _ForbiddenContributionFormScaffold(
        title: 'Modifier la contribution',
        message: err is ApiException
            ? err.message
            : 'Impossible de charger cette contribution.',
        onBack: () =>
            context.go(AppRoutes.contributionDetail(widget.contributionId)),
      ),
      data: (contribution) {
        if (!contribution.canBeModified) {
          return _ForbiddenContributionFormScaffold(
            title: 'Modification impossible',
            message:
                'Une contribution annulée ne peut plus être modifiée.',
            onBack: () => context.go(
              AppRoutes.contributionDetail(widget.contributionId),
            ),
          );
        }

        _populateFrom(contribution);

        return _ContributionFormScaffold(
          title: 'Modifier ${contribution.reference}',
          submitLabel: 'Enregistrer les modifications',
          formKey: _formKey,
          formState: formState,
          amountCtrl: _amountCtrl,
          notesCtrl: _notesCtrl,
          categoryId: _categoryId,
          existingCategory: _existingCategory,
          onCategoryChanged: (v) => setState(() => _categoryId = v),
          currencyCode: _currencyCode,
          onCurrencyChanged: (v) {
            if (v != null) setState(() => _currencyCode = v);
          },
          paymentMethod: _paymentMethod,
          onPaymentMethodChanged: (v) {
            if (v != null) setState(() => _paymentMethod = v);
          },
          contributedAt: _contributedAt,
          onContributedAtChanged: (v) => setState(() => _contributedAt = v),
          selectedMember: _selectedMember,
          onPickMember: canViewMembers
              ? () async {
                  final picked = await ContributionMemberPickerSheet.show(
                    context,
                    selectedMemberId: _selectedMember?.id,
                  );
                  if (picked != null && mounted) {
                    setState(() => _selectedMember = picked);
                  }
                }
              : null,
          onClearMember: () => setState(() => _selectedMember = null),
          canViewMembers: canViewMembers,
          selectedEvent: _selectedEvent,
          onPickEvent: canViewEvents
              ? () async {
                  final picked = await ContributionEventPickerSheet.show(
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
          onBack: () =>
              context.go(AppRoutes.contributionDetail(widget.contributionId)),
          onSubmit: _submit,
        );
      },
    );
  }
}

class _ContributionFormScaffold extends StatelessWidget {
  const _ContributionFormScaffold({
    required this.title,
    required this.submitLabel,
    required this.formKey,
    required this.formState,
    required this.amountCtrl,
    required this.notesCtrl,
    required this.categoryId,
    this.existingCategory,
    required this.onCategoryChanged,
    required this.currencyCode,
    required this.onCurrencyChanged,
    required this.paymentMethod,
    required this.onPaymentMethodChanged,
    required this.contributedAt,
    required this.onContributedAtChanged,
    required this.selectedMember,
    required this.onPickMember,
    required this.onClearMember,
    required this.canViewMembers,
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
  final ContributionActionState formState;
  final TextEditingController amountCtrl;
  final TextEditingController notesCtrl;
  final int? categoryId;
  final ContributionCategory? existingCategory;
  final ValueChanged<int?> onCategoryChanged;
  final String currencyCode;
  final ValueChanged<String?> onCurrencyChanged;
  final String paymentMethod;
  final ValueChanged<String?> onPaymentMethodChanged;
  final DateTime contributedAt;
  final ValueChanged<DateTime> onContributedAtChanged;
  final ContributionMember? selectedMember;
  final VoidCallback? onPickMember;
  final VoidCallback onClearMember;
  final bool canViewMembers;
  final ContributionEvent? selectedEvent;
  final VoidCallback? onPickEvent;
  final VoidCallback onClearEvent;
  final bool canViewEvents;
  final VoidCallback onBack;
  final VoidCallback onSubmit;

  Future<void> _pickDateTime(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: contributedAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(contributedAt),
    );
    if (time == null) {
      onContributedAtChanged(
        DateTime(
          date.year,
          date.month,
          date.day,
          contributedAt.hour,
          contributedAt.minute,
        ),
      );
      return;
    }

    onContributedAtChanged(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final categories = [...ContributionCategory.seededDefaults];
    if (existingCategory != null &&
        !categories.any((c) => c.id == existingCategory!.id)) {
      categories.add(existingCategory!);
    }

    final currencyCodes = ContributionCurrency.seededDefaults
        .map((c) => c.code)
        .toList();
    if (!currencyCodes.contains(currencyCode)) {
      currencyCodes.add(currencyCode);
    }

    final categoryError = formState.firstFieldError('category_id');
    final amountError = formState.firstFieldError('amount');
    final currencyError =
        formState.firstFieldError('currency_code') ??
        formState.firstFieldError('currency_id');
    final paymentError = formState.firstFieldError('payment_method');
    final dateError =
        formState.firstFieldError('contributed_at') ??
        formState.firstFieldError('contribution_date');
    final memberError = formState.firstFieldError('member_id');
    final eventError = formState.firstFieldError('event_id');
    final notesError = formState.firstFieldError('notes');

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spaceLG,
                  AppDimensions.spaceMD,
                  AppDimensions.spaceLG,
                  AppDimensions.spaceSM,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: onBack,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surfaceGlass,
                        side: const BorderSide(color: AppColors.borderGlass),
                      ),
                      icon: const Icon(
                        Icons.close_rounded,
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
                          if (formState.error != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(
                                AppDimensions.spaceMD,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.errorBgSubtle,
                                borderRadius: AppDimensions.borderRadiusCard,
                                border: Border.all(color: AppColors.error),
                              ),
                              child: Text(
                                formState.error!,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spaceLG),
                          ],

                          // ── Catégorie ───────────────────────────────────
                          _FieldLabel('Catégorie *'),
                          DropdownButtonFormField<int>(
                            initialValue: categoryId,
                            decoration: InputDecoration(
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
                            validator: (v) =>
                                v == null ? 'La catégorie est requise.' : null,
                          ),
                          const SizedBox(height: AppDimensions.spaceLG),

                          // ── Montant et Devise ───────────────────────────
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _FieldLabel('Montant *'),
                                    TextFormField(
                                      controller: amountCtrl,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      style: textTheme.bodyLarge?.copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Ex. 150.00',
                                        errorText: amountError,
                                      ),
                                      validator: ContributionAmountFormatter
                                          .validateInput,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppDimensions.spaceMD),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _FieldLabel('Devise *'),
                                    DropdownButtonFormField<String>(
                                      initialValue: currencyCode,
                                      decoration: InputDecoration(
                                        errorText: currencyError,
                                      ),
                                      items: [
                                        for (final code in currencyCodes)
                                          DropdownMenuItem<String>(
                                            value: code,
                                            child: Text(code),
                                          ),
                                      ],
                                      onChanged: onCurrencyChanged,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppDimensions.spaceLG),

                          // ── Mode de réception ───────────────────────────
                          _FieldLabel('Mode de réception *'),
                          DropdownButtonFormField<String>(
                            initialValue: paymentMethod,
                            decoration: InputDecoration(
                              errorText: paymentError,
                            ),
                            items: [
                              for (final method
                                  in ContributionPaymentMethod.all)
                                DropdownMenuItem<String>(
                                  value: method,
                                  child: Text(
                                    ContributionPaymentMethod.labelOf(method),
                                  ),
                                ),
                            ],
                            onChanged: onPaymentMethodChanged,
                          ),
                          const SizedBox(height: AppDimensions.spaceLG),

                          // ── Date de contribution ────────────────────────
                          _FieldLabel('Date et heure de contribution *'),
                          InkWell(
                            onTap: () => _pickDateTime(context),
                            borderRadius: AppDimensions.borderRadiusInput,
                            child: InputDecorator(
                              decoration: InputDecoration(
                                errorText: dateError,
                                suffixIcon: const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 18,
                                ),
                              ),
                              child: Text(
                                ContributionDateFormatter.formatDateTime(
                                  contributedAt,
                                ),
                                style: textTheme.bodyLarge?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceLG),

                          // ── Fidèle associé (facultatif) ─────────────────
                          _FieldLabel('Fidèle associé (facultatif)'),
                          _SelectorTile(
                            icon: selectedMember != null
                                ? Icons.person_outline_rounded
                                : Icons.person_off_outlined,
                            title: selectedMember != null
                                ? selectedMember!.fullName
                                : 'Contribution anonyme',
                            subtitle: selectedMember != null
                                ? selectedMember!.memberNumber
                                : canViewMembers
                                    ? 'Appuyez pour associer un fidèle'
                                    : 'Permission members.view requise pour parcourir',
                            errorText: memberError,
                            onTap: onPickMember,
                            onClear:
                                selectedMember != null ? onClearMember : null,
                          ),
                          const SizedBox(height: AppDimensions.spaceLG),

                          // ── Événement lié (facultatif) ──────────────────
                          _FieldLabel('Événement lié (facultatif)'),
                          _SelectorTile(
                            icon: Icons.event_available_outlined,
                            title: selectedEvent != null
                                ? selectedEvent!.title
                                : 'Aucun événement lié',
                            subtitle: selectedEvent != null
                                ? 'Événement associé'
                                : canViewEvents
                                    ? 'Appuyez pour lier à un événement'
                                    : 'Permission events.view requise pour parcourir',
                            errorText: eventError,
                            onTap: onPickEvent,
                            onClear:
                                selectedEvent != null ? onClearEvent : null,
                          ),
                          const SizedBox(height: AppDimensions.spaceLG),

                          // ── Notes ───────────────────────────────────────
                          _FieldLabel('Notes ou observation (facultatif)'),
                          TextFormField(
                            controller: notesCtrl,
                            maxLines: 3,
                            maxLength: 5000,
                            decoration: InputDecoration(
                              hintText: 'Précisions complémentaires…',
                              errorText: notesError,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.space2XL),

                          // ── Bouton de soumission ────────────────────────
                          SizedBox(
                            width: double.infinity,
                            height: AppDimensions.buttonHeight,
                            child: ElevatedButton(
                              onPressed: formState.isLoading ? null : onSubmit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.textOnDarkPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppDimensions.borderRadiusCard,
                                ),
                              ),
                              child: formState.isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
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
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spaceXS),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SelectorTile extends StatelessWidget {
  const _SelectorTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.errorText,
    this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? errorText;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: AppDimensions.borderRadiusInput,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceMD,
              vertical: AppDimensions.spaceMD,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceLightCard,
              borderRadius: AppDimensions.borderRadiusInput,
              border: Border.all(
                color: errorText != null
                    ? AppColors.error
                    : AppColors.borderLightSubtle,
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: AppColors.secondary),
                const SizedBox(width: AppDimensions.spaceMD),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onClear != null)
                  IconButton(
                    onPressed: onClear,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.textMuted,
                    ),
                    tooltip: 'Effacer',
                  )
                else if (onTap != null)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppDimensions.spaceXS),
          Text(
            errorText!,
            style: textTheme.bodySmall?.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}

class _ForbiddenContributionFormScaffold extends StatelessWidget {
  const _ForbiddenContributionFormScaffold({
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
                    size: 56,
                    color: AppColors.textOnDarkSecondary,
                  ),
                  const SizedBox(height: AppDimensions.spaceLG),
                  Text(
                    title,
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

