import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../shared/widgets/paroisse_success_screen.dart';
import '../../../auth/data/models/auth_user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/expense_model.dart';
import '../providers/expense_providers.dart';
import '../widgets/expense_list_widgets.dart';

/// Écran de détails d'une dépense paroissiale.
class ExpenseDetailPage extends ConsumerWidget {
  const ExpenseDetailPage({super.key, required this.expenseId});

  final int expenseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final canView = user?.hasPermission('expenses.view') ?? false;

    if (!canView) {
      return Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: AppColors.screenBackgroundGradient,
          ),
          child: SafeArea(
            child: Column(
              children: [
                _ExpenseDetailAppBar(
                  title: 'Détails de la dépense',
                  onBack: () => context.go(AppRoutes.dashboard),
                ),
                const Expanded(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppDimensions.space2XL),
                      child: Text(
                        'Vous n\'avez pas la permission de consulter cette dépense.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textOnDarkPrimary),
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

    final asyncExpense = ref.watch(expenseDetailProvider(expenseId));

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: asyncExpense.when(
            loading: () => _loadingView(context),
            error: (err, _) => _errorView(context, ref, err),
            data: (expense) => _detailView(context, ref, expense, user),
          ),
        ),
      ),
    );
  }

  Widget _loadingView(BuildContext context) {
    return Column(
      children: [
        _ExpenseDetailAppBar(
          title: 'Détails de la dépense',
          onBack: () => context.go(AppRoutes.expenses),
        ),
        const Expanded(
          child: Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          ),
        ),
      ],
    );
  }

  Widget _errorView(BuildContext context, WidgetRef ref, Object err) {
    final message =
        err is ApiException ? err.message : 'Chargement impossible.';
    return Column(
      children: [
        _ExpenseDetailAppBar(
          title: 'Détails de la dépense',
          onBack: () => context.go(AppRoutes.expenses),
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
            child: ExpenseListError(
              message: message,
              onRetry: () =>
                  ref.read(expenseDetailProvider(expenseId).notifier).refresh(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailView(
    BuildContext context,
    WidgetRef ref,
    ExpenseModel expense,
    AuthUser? user,
  ) {
    final canUpdate = user?.hasPermission('expenses.update') ?? false;
    final canCancel = user?.hasPermission('expenses.cancel') ?? false;
    final actionState = ref.watch(expenseActionProvider);
    final textTheme = Theme.of(context).textTheme;
    final spentAt = expense.spentAtDateTime;
    final cancelledAt = expense.cancelledAtDateTime;
    final createdAt = expense.createdAtDateTime;

    return Column(
      children: [
        _ExpenseDetailAppBar(
          title: 'Détails de la dépense',
          onBack: () => context.go(AppRoutes.expenses),
          trailing: (canUpdate && expense.canBeModified)
              ? IconButton(
                  onPressed: () =>
                      context.go(AppRoutes.expenseEdit(expense.id)),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surfaceGlass,
                    side: const BorderSide(color: AppColors.borderGlass),
                  ),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.textOnDarkPrimary,
                    size: 20,
                  ),
                )
              : null,
        ),

        // ── En-tête financier sombre ────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.spaceXL,
            AppDimensions.spaceSM,
            AppDimensions.spaceXL,
            AppDimensions.spaceXL,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spaceMD,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceGlass,
                      borderRadius: AppDimensions.borderRadiusPill,
                      border: Border.all(color: AppColors.borderGlass),
                    ),
                    child: Text(
                      expense.reference,
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.textOnDarkPrimary,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spaceSM),
                  ExpenseStatusBadge(status: expense.status),
                ],
              ),
              const SizedBox(height: AppDimensions.spaceMD),
              Text(
                expense.formattedAmount,
                style: textTheme.displayLarge?.copyWith(
                  fontSize: 30,
                  color: AppColors.errorOnDark,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  decoration:
                      expense.isCancelled ? TextDecoration.lineThrough : null,
                ),
              ),
              const SizedBox(height: AppDimensions.spaceXS),
              Text(
                expense.label,
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.textOnDarkPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                expense.categoryName,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textOnDarkSecondary,
                ),
              ),
            ],
          ),
        ),

        // ── Feuille claire ──────────────────────────────────────────────────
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
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(expenseDetailProvider(expenseId).notifier).refresh(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spaceXL,
                  AppDimensions.spaceXL,
                  AppDimensions.spaceXL,
                  AppDimensions.space2XL,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionCard(
                      title: 'Informations de la dépense',
                      children: [
                        _InfoRow(
                          icon: Icons.label_outline_rounded,
                          label: 'Libellé',
                          value: expense.label,
                        ),
                        _InfoRow(
                          icon: Icons.category_outlined,
                          label: 'Catégorie',
                          value: expense.categoryName,
                        ),
                        _InfoRow(
                          icon: Icons.payments_outlined,
                          label: 'Montant',
                          value: expense.formattedAmount,
                          tabular: true,
                        ),
                        _InfoRow(
                          icon: Icons.currency_exchange_rounded,
                          label: 'Devise',
                          value: expense.currency != null
                              ? '${expense.currency!.name} (${expense.currency!.code})'
                              : 'Devise #${expense.currencyId}',
                        ),
                        _InfoRow(
                          icon: Icons.calendar_today_outlined,
                          label: 'Date de dépense',
                          value: spentAt != null
                              ? ExpenseDateFormatter.formatDateTime(spentAt)
                              : expense.spentAt,
                          tabular: true,
                        ),
                        _InfoRow(
                          icon: Icons.account_balance_wallet_outlined,
                          label: 'Mode de paiement',
                          value: expense.paymentMethodLabel,
                        ),
                        if (expense.event != null || expense.eventId != null)
                          _InfoRow(
                            icon: Icons.event_available_outlined,
                            label: 'Événement lié',
                            value: expense.event?.title ??
                                'Événement #${expense.eventId}',
                          ),
                      ],
                    ),

                    if (expense.description != null &&
                        expense.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: AppDimensions.spaceLG),
                      _SectionCard(
                        title: 'Description / Motif',
                        children: [
                          Text(
                            expense.description!,
                            style: textTheme.bodyLarge?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: AppDimensions.spaceLG),
                    _SectionCard(
                      title: 'Traçabilité',
                      children: [
                        if (expense.recordedByUser != null)
                          _InfoRow(
                            icon: Icons.badge_outlined,
                            label: 'Enregistrée par',
                            value: expense.recordedByUser!.name,
                          ),
                        if (createdAt != null)
                          _InfoRow(
                            icon: Icons.schedule_rounded,
                            label: 'Enregistrée le',
                            value: ExpenseDateFormatter.formatDateTime(
                              createdAt,
                            ),
                            tabular: true,
                          ),
                        if (expense.isCancelled) ...[
                          if (cancelledAt != null)
                            _InfoRow(
                              icon: Icons.event_busy_outlined,
                              label: 'Annulée le',
                              value: ExpenseDateFormatter.formatDateTime(
                                cancelledAt,
                              ),
                              tabular: true,
                            ),
                          if (expense.cancelledByUser != null)
                            _InfoRow(
                              icon: Icons.person_outline_rounded,
                              label: 'Annulée par',
                              value: expense.cancelledByUser!.name,
                            ),
                          if (expense.cancellationReason != null &&
                              expense.cancellationReason!.isNotEmpty)
                            _InfoRow(
                              icon: Icons.info_outline_rounded,
                              label: 'Motif d\'annulation',
                              value: expense.cancellationReason!,
                            ),
                        ],
                      ],
                    ),

                    if (canCancel && expense.canBeCancelled) ...[
                      const SizedBox(height: AppDimensions.space2XL),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: actionState.isLoading
                              ? null
                              : () => _confirmCancel(context, ref, expense),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                            padding: const EdgeInsets.symmetric(
                              vertical: AppDimensions.spaceMD,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppDimensions.borderRadiusPill,
                            ),
                          ),
                          icon: actionState.isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.error,
                                  ),
                                )
                              : const Icon(Icons.block_rounded, size: 18),
                          label: const Text(
                            'Annuler la dépense',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    ExpenseModel expense,
  ) async {
    final confirmedReason = await showDialog<String>(
      context: context,
      builder: (_) => _CancelExpenseDialog(expense: expense),
    );

    if (confirmedReason == null || !context.mounted) return;

    final updated = await ref
        .read(expenseActionProvider.notifier)
        .cancel(expense.id, reason: confirmedReason);

    if (!context.mounted) return;

    if (updated == null) {
      final err =
          ref.read(expenseActionProvider).error ?? 'Annulation impossible.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    ref.read(expenseDetailProvider(expense.id).notifier).update(updated);
    ref.read(expenseListProvider.notifier).replaceExpense(updated);

    context.go(
      AppRoutes.success,
      extra: ParoisseSuccessArgs(
        title: 'Dépense annulée',
        message:
            'La dépense ${updated.reference} a été annulée avec succès.',
        icon: Icons.block_rounded,
        accentColor: AppColors.warningOnDark,
        details: [
          ParoisseSuccessDetail(label: 'Référence', value: updated.reference),
          ParoisseSuccessDetail(label: 'Libellé', value: updated.label),
          ParoisseSuccessDetail(
            label: 'Montant',
            value: updated.formattedAmount,
          ),
          if (updated.cancellationReason != null)
            ParoisseSuccessDetail(
              label: 'Motif',
              value: updated.cancellationReason!,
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
}

class _ExpenseDetailAppBar extends StatelessWidget {
  const _ExpenseDetailAppBar({
    required this.title,
    required this.onBack,
    this.trailing,
  });

  final String title;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
              Icons.arrow_back_rounded,
              color: AppColors.textOnDarkPrimary,
              size: 20,
            ),
          ),
          const SizedBox(width: AppDimensions.spaceMD),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.textOnDarkPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spaceLG),
      decoration: BoxDecoration(
        color: AppColors.surfaceLightCard,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.borderLightSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.tabular = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spaceMD),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: AppDimensions.spaceMD),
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
                const SizedBox(height: 2),
                Text(
                  value,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontFeatures:
                        tabular ? const [FontFeature.tabularFigures()] : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CancelExpenseDialog extends StatefulWidget {
  const _CancelExpenseDialog({required this.expense});

  final ExpenseModel expense;

  @override
  State<_CancelExpenseDialog> createState() => _CancelExpenseDialogState();
}

class _CancelExpenseDialogState extends State<_CancelExpenseDialog> {
  final _reasonCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AlertDialog(
      backgroundColor: AppColors.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: AppDimensions.borderRadiusCard,
      ),
      title: Text(
        'Annuler la dépense ?',
        style: textTheme.titleLarge?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'La dépense ${widget.expense.reference} (${widget.expense.formattedAmount}) '
              'sera marquée comme annulée et exclue des totaux actifs, '
              'tout en conservant son historique.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            TextFormField(
              controller: _reasonCtrl,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Motif d\'annulation *',
                hintText: 'Ex. Erreur de saisie ou dépense non exécutée',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Le motif d\'annulation est requis.';
                }
                if (v.trim().length > 500) {
                  return 'Le motif ne peut pas dépasser 500 caractères.';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Retour'),
        ),
        TextButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(_reasonCtrl.text.trim());
            }
          },
          child: Text(
            'Confirmer l\'annulation',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

