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
import '../../data/models/contribution_model.dart';
import '../providers/contribution_providers.dart';
import '../widgets/contribution_list_widgets.dart';

/// Écran de détails d'une contribution paroissiale.
class ContributionDetailPage extends ConsumerWidget {
  const ContributionDetailPage({super.key, required this.contributionId});

  final int contributionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final canView = user?.hasPermission('contributions.view') ?? false;

    if (!canView) {
      return Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: AppColors.screenBackgroundGradient,
          ),
          child: SafeArea(
            child: Column(
              children: [
                _ContributionDetailAppBar(
                  title: 'Détails de la contribution',
                  onBack: () => context.go(AppRoutes.dashboard),
                ),
                const Expanded(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppDimensions.space2XL),
                      child: Text(
                        'Vous n\'avez pas la permission de consulter cette contribution.',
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

    final asyncContribution =
        ref.watch(contributionDetailProvider(contributionId));

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: asyncContribution.when(
            loading: () => _loadingView(context),
            error: (err, _) => _errorView(context, ref, err),
            data: (contribution) =>
                _detailView(context, ref, contribution, user),
          ),
        ),
      ),
    );
  }

  Widget _loadingView(BuildContext context) {
    return Column(
      children: [
        _ContributionDetailAppBar(
          title: 'Détails de la contribution',
          onBack: () => context.go(AppRoutes.contributions),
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
        _ContributionDetailAppBar(
          title: 'Détails de la contribution',
          onBack: () => context.go(AppRoutes.contributions),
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
            child: ContributionListError(
              message: message,
              onRetry: () => ref
                  .read(contributionDetailProvider(contributionId).notifier)
                  .refresh(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailView(
    BuildContext context,
    WidgetRef ref,
    ContributionModel contribution,
    AuthUser? user,
  ) {
    final canUpdate = user?.hasPermission('contributions.update') ?? false;
    final canCancel = user?.hasPermission('contributions.cancel') ?? false;
    final actionState = ref.watch(contributionActionProvider);
    final textTheme = Theme.of(context).textTheme;
    final contributedAt = contribution.contributedAtDateTime;
    final cancelledAt = contribution.cancelledAtDateTime;

    return Column(
      children: [
        _ContributionDetailAppBar(
          title: 'Détails de la contribution',
          onBack: () => context.go(AppRoutes.contributions),
          trailing: (canUpdate && contribution.canBeModified)
              ? IconButton(
                  onPressed: () => context.go(
                    AppRoutes.contributionEdit(contribution.id),
                  ),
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
                      contribution.reference,
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.textOnDarkPrimary,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spaceSM),
                  ContributionStatusBadge(status: contribution.status),
                ],
              ),
              const SizedBox(height: AppDimensions.spaceMD),
              Text(
                contribution.formattedAmount,
                style: textTheme.displayLarge?.copyWith(
                  fontSize: 30,
                  color: contribution.isCancelled
                      ? AppColors.errorOnDark
                      : AppColors.textOnDarkPrimary,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  decoration: contribution.isCancelled
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
              const SizedBox(height: AppDimensions.spaceXS),
              Text(
                contribution.categoryName,
                style: textTheme.titleMedium?.copyWith(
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
              onRefresh: () => ref
                  .read(contributionDetailProvider(contributionId).notifier)
                  .refresh(),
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
                      title: 'Informations de la contribution',
                      children: [
                        _InfoRow(
                          icon: Icons.category_outlined,
                          label: 'Catégorie',
                          value: contribution.categoryName,
                        ),
                        _InfoRow(
                          icon: Icons.payments_outlined,
                          label: 'Montant',
                          value: contribution.formattedAmount,
                          tabular: true,
                        ),
                        _InfoRow(
                          icon: Icons.currency_exchange_rounded,
                          label: 'Devise',
                          value: contribution.currency != null
                              ? '${contribution.currency!.name} (${contribution.currency!.code})'
                              : 'Devise #${contribution.currencyId}',
                        ),
                        _InfoRow(
                          icon: Icons.calendar_today_outlined,
                          label: 'Date de contribution',
                          value: contributedAt != null
                              ? ContributionDateFormatter.formatDateTime(
                                  contributedAt,
                                )
                              : contribution.contributedAt,
                          tabular: true,
                        ),
                        _InfoRow(
                          icon: Icons.account_balance_wallet_outlined,
                          label: 'Mode de réception',
                          value: contribution.paymentMethodLabel,
                        ),
                        _InfoRow(
                          icon: contribution.isAnonymous
                              ? Icons.person_off_outlined
                              : Icons.person_outline_rounded,
                          label: 'Fidèle associé',
                          value: contribution.member != null
                              ? '${contribution.member!.fullName} (${contribution.member!.memberNumber})'
                              : contribution.memberDisplayName,
                        ),
                        if (contribution.event != null ||
                            contribution.eventId != null)
                          _InfoRow(
                            icon: Icons.event_available_outlined,
                            label: 'Événement lié',
                            value: contribution.event?.title ??
                                'Événement #${contribution.eventId}',
                          ),
                      ],
                    ),

                    if (contribution.notes != null &&
                        contribution.notes!.isNotEmpty) ...[
                      const SizedBox(height: AppDimensions.spaceLG),
                      _SectionCard(
                        title: 'Notes et observations',
                        children: [
                          Text(
                            contribution.notes!,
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
                        if (contribution.recordedByUser != null)
                          _InfoRow(
                            icon: Icons.badge_outlined,
                            label: 'Enregistrée par',
                            value: contribution.recordedByUser!.name,
                          ),
                        if (contribution.isCancelled) ...[
                          if (cancelledAt != null)
                            _InfoRow(
                              icon: Icons.event_busy_outlined,
                              label: 'Annulée le',
                              value: ContributionDateFormatter.formatDateTime(
                                cancelledAt,
                              ),
                              tabular: true,
                            ),
                          if (contribution.cancelledByUser != null)
                            _InfoRow(
                              icon: Icons.person_outline_rounded,
                              label: 'Annulée par',
                              value: contribution.cancelledByUser!.name,
                            ),
                          if (contribution.cancellationReason != null)
                            _InfoRow(
                              icon: Icons.info_outline_rounded,
                              label: 'Motif d\'annulation',
                              value: contribution.cancellationReason!,
                            ),
                        ],
                      ],
                    ),

                    if ((canUpdate && contribution.canBeModified) ||
                        (canCancel && contribution.canBeCancelled)) ...[
                      const SizedBox(height: AppDimensions.space2XL),
                      if (canUpdate && contribution.canBeModified)
                        SizedBox(
                          width: double.infinity,
                          height: AppDimensions.buttonHeight,
                          child: ElevatedButton.icon(
                            onPressed: actionState.isLoading
                                ? null
                                : () => context.go(
                                      AppRoutes.contributionEdit(
                                        contribution.id,
                                      ),
                                    ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.textOnDarkPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: AppDimensions.borderRadiusCard,
                              ),
                            ),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text(
                              'Modifier la contribution',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      if (canUpdate &&
                          contribution.canBeModified &&
                          canCancel &&
                          contribution.canBeCancelled)
                        const SizedBox(height: AppDimensions.spaceMD),
                      if (canCancel && contribution.canBeCancelled)
                        SizedBox(
                          width: double.infinity,
                          height: AppDimensions.buttonHeight,
                          child: OutlinedButton.icon(
                            onPressed: actionState.isLoading
                                ? null
                                : () => _confirmCancel(
                                      context,
                                      ref,
                                      contribution,
                                    ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: const BorderSide(color: AppColors.error),
                              shape: RoundedRectangleBorder(
                                borderRadius: AppDimensions.borderRadiusCard,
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
                                : const Icon(Icons.cancel_outlined, size: 18),
                            label: const Text(
                              'Annuler la contribution',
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
    ContributionModel contribution,
  ) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _CancelContributionDialog(contribution: contribution),
    );

    if (reason == null || reason.isEmpty || !context.mounted) return;

    final updated = await ref
        .read(contributionActionProvider.notifier)
        .cancel(contribution.id, reason: reason);

    if (!context.mounted) return;

    if (updated == null) {
      final error = ref.read(contributionActionProvider).error ??
          'Impossible d\'annuler cette contribution.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.error),
      );
      return;
    }

    ref.read(contributionDetailProvider(contribution.id).notifier).update(updated);
    ref.read(contributionListProvider.notifier).replaceContribution(updated);

    context.go(
      AppRoutes.success,
      extra: ParoisseSuccessArgs(
        title: 'Contribution annulée',
        message:
            'La contribution ${updated.reference} a été annulée et son historique a été conservé.',
        icon: Icons.cancel_outlined,
        accentColor: AppColors.warningOnDark,
        details: [
          ParoisseSuccessDetail(label: 'Référence', value: updated.reference),
          ParoisseSuccessDetail(
            label: 'Montant',
            value: updated.formattedAmount,
          ),
          ParoisseSuccessDetail(label: 'Statut', value: updated.statusLabel),
          if (updated.cancellationReason != null)
            ParoisseSuccessDetail(
              label: 'Motif',
              value: updated.cancellationReason!,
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
}

class _ContributionDetailAppBar extends StatelessWidget {
  const _ContributionDetailAppBar({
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
    final textTheme = Theme.of(context).textTheme;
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
            style: textTheme.titleMedium?.copyWith(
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
          Icon(icon, size: 18, color: AppColors.secondary),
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
                    fontFeatures: tabular
                        ? const [FontFeature.tabularFigures()]
                        : null,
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

class _CancelContributionDialog extends StatefulWidget {
  const _CancelContributionDialog({required this.contribution});

  final ContributionModel contribution;

  @override
  State<_CancelContributionDialog> createState() =>
      _CancelContributionDialogState();
}

class _CancelContributionDialogState extends State<_CancelContributionDialog> {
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
        'Annuler cette contribution ?',
        style: textTheme.titleLarge?.copyWith(color: AppColors.textPrimary),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'La contribution ${widget.contribution.reference} (${widget.contribution.formattedAmount}) sera marquée comme annulée et exclue des futurs totaux, tout en conservant son historique.',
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
                hintText: 'Ex. Erreur de saisie du montant…',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Le motif d\'annulation est requis.';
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

