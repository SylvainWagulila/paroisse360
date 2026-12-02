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
import '../../data/models/event_model.dart';
import '../providers/event_providers.dart';
import '../widgets/event_list_widgets.dart';

/// Écran de détails d'un événement paroissial.
class EventDetailPage extends ConsumerWidget {
  const EventDetailPage({super.key, required this.eventId});

  final int eventId;

  void _navigateBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.events);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final canView = user?.hasPermission('events.view') ?? false;

    if (!canView) {
      return Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: AppColors.screenBackgroundGradient,
          ),
          child: SafeArea(
            child: Column(
              children: [
                _EventDetailAppBar(
                  title: 'Détails de l\'événement',
                  onBack: () => context.go(AppRoutes.dashboard),
                ),
                const Expanded(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppDimensions.space2XL),
                      child: Text(
                        'Vous n\'avez pas la permission de consulter cet événement.',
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

    final asyncEvent = ref.watch(eventDetailProvider(eventId));

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: asyncEvent.when(
            loading: () => _loadingView(context),
            error: (err, _) => _errorView(context, ref, err),
            data: (event) => _detailView(context, ref, event, user),
          ),
        ),
      ),
    );
  }

  Widget _loadingView(BuildContext context) {
    return Column(
      children: [
        _EventDetailAppBar(
          title: 'Détails de l\'événement',
          onBack: () => _navigateBack(context),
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
        _EventDetailAppBar(
          title: 'Détails de l\'événement',
          onBack: () => _navigateBack(context),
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
            child: EventListError(
              message: message,
              onRetry: () =>
                  ref.read(eventDetailProvider(eventId).notifier).refresh(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailView(
    BuildContext context,
    WidgetRef ref,
    EventModel event,
    AuthUser? user,
  ) {
    final canUpdate = user?.hasPermission('events.update') ?? false;
    final canCancel = user?.hasPermission('events.cancel') ?? false;
    final actionState = ref.watch(eventActionProvider);
    final textTheme = Theme.of(context).textTheme;

    final startsAt = event.startsAtDateTime;
    final endsAt = event.endsAtDateTime;

    return Column(
      children: [
        _EventDetailAppBar(
          title: 'Détails de l\'événement',
          onBack: () => _navigateBack(context),
          trailing: (canUpdate && event.canBeModified)
              ? IconButton(
                  onPressed: () => context.push(AppRoutes.eventEdit(event.id)),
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
                  ref.read(eventDetailProvider(eventId).notifier).refresh(),
              color: AppColors.primary,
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
                    // ── En-tête de l'événement ──────────────────────────────
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppDimensions.spaceLG),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLightCard,
                        borderRadius: AppDimensions.borderRadiusCard,
                        border: Border.all(color: AppColors.borderLightSubtle),
                        boxShadow: AppDimensions.lightCardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              EventStatusBadge(status: event.status),
                              if (event.type != null) ...[
                                const SizedBox(width: AppDimensions.spaceSM),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppDimensions.spaceSM,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceLight,
                                    borderRadius:
                                        AppDimensions.borderRadiusPill,
                                    border: Border.all(
                                      color: AppColors.borderLightSubtle,
                                    ),
                                  ),
                                  child: Text(
                                    event.typeLabel,
                                    style: textTheme.labelSmall?.copyWith(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),
                          Text(
                            event.title,
                            style: textTheme.headlineMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (startsAt != null) ...[
                            const SizedBox(height: AppDimensions.spaceMD),
                            Row(
                              children: [
                                const Icon(
                                  Icons.event_outlined,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: AppDimensions.spaceSM),
                                Expanded(
                                  child: Text(
                                    endsAt != null
                                        ? 'Du ${EventDateFormatter.formatDateTime(startsAt)} au ${EventDateFormatter.formatDateTime(endsAt)}'
                                        : 'Le ${EventDateFormatter.formatDateTime(startsAt)}',
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    if (event.isCancelled) ...[
                      const SizedBox(height: AppDimensions.spaceLG),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppDimensions.spaceMD),
                        decoration: BoxDecoration(
                          color: AppColors.errorBgSubtle,
                          borderRadius: AppDimensions.borderRadiusInput,
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.cancel_outlined,
                              color: AppColors.error,
                              size: 20,
                            ),
                            const SizedBox(width: AppDimensions.spaceSM),
                            Expanded(
                              child: Text(
                                'Cet événement est annulé. Il reste consultable mais ne peut plus être modifié.',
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

                    const SizedBox(height: AppDimensions.spaceLG),

                    // ── Informations complémentaires ────────────────────────
                    Container(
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
                            'Informations',
                            style: textTheme.titleMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceMD),
                          _InfoRow(
                            icon: Icons.location_on_outlined,
                            label: 'Lieu',
                            value: event.location ?? 'Non renseigné',
                          ),
                          const Divider(
                            color: AppColors.dividerLight,
                            height: 20,
                          ),
                          _InfoRow(
                            icon: Icons.person_outline_rounded,
                            label: 'Responsable',
                            value: event.manager?.name ?? 'Non assigné',
                          ),
                          if (event.formattedCollectionTarget != null) ...[
                            const Divider(
                              color: AppColors.dividerLight,
                              height: 20,
                            ),
                            _InfoRow(
                              icon: Icons.savings_outlined,
                              label: 'Objectif de collecte',
                              value: event.formattedCollectionTarget!,
                              tabular: true,
                            ),
                          ],
                          if (event.description != null) ...[
                            const Divider(
                              color: AppColors.dividerLight,
                              height: 20,
                            ),
                            Text(
                              'Description',
                              style: textTheme.labelMedium?.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spaceXS),
                            Text(
                              event.description!,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: AppDimensions.space2XL),

                    // ── Actions métier autorisées ───────────────────────────
                    if (canUpdate && event.canBeModified)
                      SizedBox(
                        width: double.infinity,
                        height: AppDimensions.buttonHeight,
                        child: ElevatedButton.icon(
                          onPressed: actionState.isLoading
                              ? null
                              : () =>
                                    context.push(AppRoutes.eventEdit(event.id)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.textOnDarkPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppDimensions.borderRadiusCard,
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Modifier l\'événement'),
                        ),
                      ),
                    if (canCancel && event.canBeCancelled) ...[
                      const SizedBox(height: AppDimensions.spaceMD),
                      SizedBox(
                        width: double.infinity,
                        height: AppDimensions.buttonHeight,
                        child: OutlinedButton.icon(
                          onPressed: actionState.isLoading
                              ? null
                              : () => _confirmCancel(context, ref, event),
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
                              : const Icon(
                                  Icons.cancel_outlined,
                                  size: 18,
                                ),
                          label: const Text('Annuler l\'événement'),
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
    EventModel event,
  ) async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String?>(
      context: context,
      builder: (dialogContext) {
        final textTheme = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          backgroundColor: AppColors.surfaceLight,
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusCard,
          ),
          title: Text(
            'Annuler l\'événement ?',
            style: textTheme.titleLarge?.copyWith(color: AppColors.textPrimary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'L\'événement « ${event.title} » sera marqué comme annulé. '
                'Son historique sera conservé.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: AppDimensions.spaceMD),
              TextField(
                controller: reasonController,
                maxLength: 500,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Motif d\'annulation (facultatif)',
                  filled: true,
                  fillColor: AppColors.surfaceLightCard,
                  border: OutlineInputBorder(
                    borderRadius: AppDimensions.borderRadiusInput,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(null),
              child: const Text('Retour'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(
                reasonController.text.trim(),
              ),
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
      },
    );

    reasonController.dispose();
    if (reason == null || !context.mounted) return;

    final updated = await ref
        .read(eventActionProvider.notifier)
        .cancel(event.id, reason: reason.isEmpty ? null : reason);

    if (!context.mounted) return;

    if (updated == null) {
      final error =
          ref.read(eventActionProvider).error ?? 'Annulation impossible.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    ref.read(eventDetailProvider(event.id).notifier).update(updated);
    ref.read(eventListProvider.notifier).replaceEvent(updated);

    context.go(
      AppRoutes.success,
      extra: ParoisseSuccessArgs(
        title: 'Événement annulé',
        message:
            'L\'événement « ${updated.title} » a été annulé. Son historique est conservé.',
        icon: Icons.event_busy_rounded,
        accentColor: AppColors.warningOnDark,
        details: [
          ParoisseSuccessDetail(label: 'Événement', value: updated.title),
          ParoisseSuccessDetail(label: 'Statut', value: updated.statusLabel),
          if (reason.isNotEmpty)
            ParoisseSuccessDetail(label: 'Motif', value: reason),
        ],
        primaryActionLabel: 'Retour aux événements',
        primaryActionIcon: Icons.list_alt_rounded,
        onPrimaryAction: (ctx) => ctx.go(AppRoutes.events),
        secondaryActionLabel: 'Voir la fiche',
        secondaryActionIcon: Icons.visibility_outlined,
        onSecondaryAction: (ctx) => ctx.go(AppRoutes.eventDetail(updated.id)),
      ),
    );
  }
}

class _EventDetailAppBar extends StatelessWidget {
  const _EventDetailAppBar({
    required this.title,
    required this.onBack,
    this.trailing,
  });

  final String title;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spaceLG,
        AppDimensions.spaceMD,
        AppDimensions.spaceLG,
        AppDimensions.spaceMD,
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
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.textOnDarkPrimary,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ?trailing,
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
    return Row(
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
                style: textTheme.labelMedium?.copyWith(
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
    );
  }
}

