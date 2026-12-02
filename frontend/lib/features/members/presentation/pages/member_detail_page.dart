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
import '../../data/models/member_model.dart';
import '../providers/member_providers.dart';
import '../widgets/member_list_widgets.dart';

/// Fiche détaillée d'un fidèle.
class MemberDetailPage extends ConsumerWidget {
  const MemberDetailPage({super.key, required this.memberId});

  final int memberId;

  void _navigateBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.members);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final canView = user?.hasPermission('members.view') ?? false;

    if (!canView) {
      return Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: AppColors.screenBackgroundGradient,
          ),
          child: SafeArea(
            child: Column(
              children: [
                _AppBar(
                  title: 'Fiche fidèle',
                  onBack: () => context.go(AppRoutes.dashboard),
                ),
                const Expanded(
                  child: Center(
                    child: Text(
                      'Vous n\'avez pas la permission de consulter cette fiche.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textOnDarkPrimary),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final asyncMember = ref.watch(memberDetailProvider(memberId));

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: asyncMember.when(
            loading: () => _loadingView(context),
            error: (err, _) => _errorView(context, ref, err),
            data: (member) => _detailView(context, ref, member, user),
          ),
        ),
      ),
    );
  }

  Widget _loadingView(BuildContext context) {
    return Column(
      children: [
        _AppBar(title: 'Fiche fidèle', onBack: () => _navigateBack(context)),
        const Expanded(
          child: Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          ),
        ),
      ],
    );
  }

  Widget _errorView(BuildContext context, WidgetRef ref, Object err) {
    final message = err is ApiException ? err.message : 'Chargement impossible.';
    return Column(
      children: [
        _AppBar(title: 'Fiche fidèle', onBack: () => _navigateBack(context)),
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
            child: MemberListError(
              message: message,
              onRetry: () => ref.read(memberDetailProvider(memberId).notifier).refresh(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailView(
    BuildContext context,
    WidgetRef ref,
    MemberModel member,
    AuthUser? user,
  ) {
    final canUpdate = user?.hasPermission('members.update') ?? false;
    final canArchive = user?.hasPermission('members.archive') ?? false;
    final canRestore = user?.hasPermission('members.restore') ?? false;
    final actionState = ref.watch(memberActionProvider);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        _AppBar(
          title: 'Fiche fidèle',
          onBack: () => _navigateBack(context),
          actions: [
            if (canUpdate && member.isActive)
              IconButton(
                onPressed: () => context.push(AppRoutes.memberEdit(member.id)),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surfaceGlass,
                  side: const BorderSide(color: AppColors.borderGlass),
                ),
                icon: const Icon(
                  Icons.edit_rounded,
                  color: AppColors.textOnDarkPrimary,
                  size: 18,
                ),
                tooltip: 'Modifier',
              ),
          ],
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── En-tête membre ───────────────────────────────────────
                  _MemberHeader(member: member),
                  const SizedBox(height: AppDimensions.space2XL),

                  // ── Informations personnelles ────────────────────────────
                  _SectionTitle(
                    title: 'Informations personnelles',
                    icon: Icons.person_outline_rounded,
                  ),
                  const SizedBox(height: AppDimensions.spaceMD),
                  _InfoRow(label: 'Nom', value: member.lastName),
                  if (member.postName != null)
                    _InfoRow(label: 'Postnom', value: member.postName!),
                  _InfoRow(label: 'Prénom', value: member.firstName),
                  _InfoRow(label: 'Sexe', value: member.genderLabel),
                  if (member.birthDate != null)
                    _InfoRow(label: 'Date de naissance', value: _formatDate(member.birthDate!)),

                  const SizedBox(height: AppDimensions.space2XL),

                  // ── Coordonnées ──────────────────────────────────────────
                  _SectionTitle(
                    title: 'Coordonnées',
                    icon: Icons.contact_phone_outlined,
                  ),
                  const SizedBox(height: AppDimensions.spaceMD),
                  _InfoRow(
                    label: 'Téléphone',
                    value: member.phone ?? 'Non renseigné',
                    muted: member.phone == null,
                  ),
                  _InfoRow(
                    label: 'Email',
                    value: member.email ?? 'Non renseigné',
                    muted: member.email == null,
                  ),
                  _InfoRow(
                    label: 'Adresse',
                    value: member.address ?? 'Non renseignée',
                    muted: member.address == null,
                  ),

                  const SizedBox(height: AppDimensions.space2XL),

                  // ── Inscription ──────────────────────────────────────────
                  _SectionTitle(
                    title: 'Inscription',
                    icon: Icons.how_to_reg_outlined,
                  ),
                  const SizedBox(height: AppDimensions.spaceMD),
                  _InfoRow(label: 'N° membre', value: member.memberNumber),
                  if (member.registrationDate != null)
                    _InfoRow(
                      label: 'Date d\'inscription',
                      value: _formatDate(member.registrationDate!),
                    ),
                  if (member.createdAt != null)
                    _InfoRow(
                      label: 'Créé le',
                      value: _formatDateTime(member.createdAt!),
                    ),

                  if (member.groups.isNotEmpty) ...[
                    const SizedBox(height: AppDimensions.space2XL),
                    _SectionTitle(
                      title: 'Groupes',
                      icon: Icons.groups_outlined,
                    ),
                    const SizedBox(height: AppDimensions.spaceMD),
                    Wrap(
                      spacing: AppDimensions.spaceSM,
                      runSpacing: AppDimensions.spaceSM,
                      children: [
                        for (final group in member.groups)
                          if (group['name'] is String)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppDimensions.spaceMD,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceLightCard,
                                borderRadius: AppDimensions.borderRadiusPill,
                                border: Border.all(
                                  color: AppColors.borderLightSubtle,
                                ),
                              ),
                              child: Text(
                                group['name'] as String,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                      ],
                    ),
                  ],

                  if (member.notes != null) ...[
                    const SizedBox(height: AppDimensions.space2XL),
                    _SectionTitle(
                      title: 'Notes',
                      icon: Icons.notes_rounded,
                    ),
                    const SizedBox(height: AppDimensions.spaceMD),
                    Container(
                      width: double.infinity,
                      padding: AppDimensions.cardPadding,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLightCard,
                        borderRadius: AppDimensions.borderRadiusCard,
                        border: Border.all(color: AppColors.borderLightSubtle),
                      ),
                      child: Text(
                        member.notes!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],

                  if (member.isArchived) ...[
                    const SizedBox(height: AppDimensions.space2XL),
                    _ArchiveInfoCard(
                      member: member,
                      formattedArchivedAt: member.archivedAt != null
                          ? _formatDateTime(member.archivedAt!)
                          : null,
                    ),
                  ],

                  const SizedBox(height: AppDimensions.space2XL),

                  // ── Actions ──────────────────────────────────────────────
                  if (member.isActive && canArchive)
                    _ArchiveButton(
                      isLoading: actionState.isLoading,
                      onPressed: actionState.isLoading
                          ? null
                          : () => _confirmArchive(context, ref, member.id),
                    ),

                  if (member.isArchived && canRestore)
                    _RestoreButton(
                      isLoading: actionState.isLoading,
                      onPressed: actionState.isLoading
                          ? null
                          : () => _confirmRestore(context, ref, member.id),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmArchive(
    BuildContext context,
    WidgetRef ref,
    int id,
  ) async {
    final result = await showDialog<({bool confirmed, String? reason})>(
      context: context,
      builder: (_) => const _ArchiveConfirmDialog(),
    );

    if (result == null || !result.confirmed || !context.mounted) return;

    final updated = await ref
        .read(memberActionProvider.notifier)
        .archive(id, reason: result.reason);

    if (updated != null) {
      ref.read(memberDetailProvider(id).notifier).update(updated);
      ref.read(memberListProvider.notifier).replaceMember(updated);
      if (context.mounted) {
        context.go(
          AppRoutes.success,
          extra: ParoisseSuccessArgs(
            title: 'Fidèle archivé',
            message:
                '${updated.fullName} (${updated.memberNumber}) a été archivé. Son historique est conservé.',
            icon: Icons.archive_outlined,
            accentColor: AppColors.warningOnDark,
            details: [
              ParoisseSuccessDetail(
                label: 'N° membre',
                value: updated.memberNumber,
              ),
              ParoisseSuccessDetail(
                label: 'Nom complet',
                value: updated.fullName,
              ),
              const ParoisseSuccessDetail(label: 'Statut', value: 'Archivé'),
              if (result.reason != null && result.reason!.trim().isNotEmpty)
                ParoisseSuccessDetail(
                  label: 'Motif',
                  value: result.reason!.trim(),
                ),
            ],
            primaryActionLabel: 'Voir la fiche',
            primaryActionIcon: Icons.visibility_outlined,
            onPrimaryAction: (ctx) => ctx.go(AppRoutes.memberDetail(id)),
            secondaryActionLabel: 'Retour aux fidèles',
            secondaryActionIcon: Icons.people_alt_outlined,
            onSecondaryAction: (ctx) => ctx.go(AppRoutes.members),
          ),
        );
      }
    } else {
      final err = ref.read(memberActionProvider).error;
      if (context.mounted && err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _confirmRestore(
    BuildContext context,
    WidgetRef ref,
    int id,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusCard),
        title: Text(
          'Restaurer ce fidèle ?',
          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
              ),
        ),
        content: Text(
          'Le fidèle redeviendra actif et apparaîtra dans la liste des membres.',
          style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Restaurer',
              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final updated = await ref
        .read(memberActionProvider.notifier)
        .restore(id);

    if (updated != null) {
      ref.read(memberDetailProvider(id).notifier).update(updated);
      ref.read(memberListProvider.notifier).replaceMember(updated);
      if (context.mounted) {
        context.go(
          AppRoutes.success,
          extra: ParoisseSuccessArgs(
            title: 'Fidèle restauré',
            message:
                '${updated.fullName} (${updated.memberNumber}) est de nouveau actif.',
            icon: Icons.unarchive_outlined,
            details: [
              ParoisseSuccessDetail(
                label: 'N° membre',
                value: updated.memberNumber,
              ),
              ParoisseSuccessDetail(
                label: 'Nom complet',
                value: updated.fullName,
              ),
              const ParoisseSuccessDetail(label: 'Statut', value: 'Actif'),
            ],
            primaryActionLabel: 'Voir la fiche',
            primaryActionIcon: Icons.visibility_outlined,
            onPrimaryAction: (ctx) => ctx.go(AppRoutes.memberDetail(id)),
            secondaryActionLabel: 'Retour aux fidèles',
            secondaryActionIcon: Icons.people_alt_outlined,
            onSecondaryAction: (ctx) => ctx.go(AppRoutes.members),
          ),
        );
      }
    } else {
      final err = ref.read(memberActionProvider).error;
      if (context.mounted && err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.error),
        );
      }
    }
  }

  String _formatDate(String iso) {
    try {
      final d = DateTime.parse(iso);
      return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    } catch (_) {
      return iso;
    }
  }

  String _formatDateTime(String iso) {
    try {
      final d = DateTime.parse(iso).toLocal();
      return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
          'à ${d.hour.toString().padLeft(2, '0')}h${d.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }
}

// ─── Sous-widgets ─────────────────────────────────────────────────────────────

class _AppBar extends StatelessWidget {
  const _AppBar({
    required this.title,
    required this.onBack,
    this.actions = const [],
  });

  final String title;
  final VoidCallback onBack;
  final List<Widget> actions;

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
          ...actions,
        ],
      ),
    );
  }
}

class _MemberHeader extends StatelessWidget {
  const _MemberHeader({required this.member});

  final MemberModel member;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final initials = _initials(member.fullName);

    return Row(
      children: [
        Container(
          width: 60,
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: member.isArchived
                ? AppColors.infoBgSubtle
                : AppColors.primary,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            initials,
            style: textTheme.headlineSmall?.copyWith(
              color: member.isArchived
                  ? AppColors.info
                  : AppColors.textOnDarkPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.spaceMD),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                member.fullName,
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(
                    member.memberNumber,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.spaceSM),
                  _StatusBadge(isArchived: member.isArchived),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.isArchived});

  final bool isArchived;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceSM,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: isArchived ? AppColors.infoBgSubtle : AppColors.successBgSubtle,
        borderRadius: AppDimensions.borderRadiusPill,
      ),
      child: Text(
        isArchived ? 'Archivé' : 'Actif',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isArchived ? AppColors.info : AppColors.success,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: AppDimensions.spaceSM),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.muted = false,
  });

  final String label;
  final String value;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spaceSM),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodyMedium?.copyWith(
                color: muted ? AppColors.textMuted : AppColors.textPrimary,
                fontWeight: muted ? FontWeight.normal : FontWeight.w500,
                fontStyle: muted ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchiveInfoCard extends StatelessWidget {
  const _ArchiveInfoCard({
    required this.member,
    this.formattedArchivedAt,
  });

  final MemberModel member;
  final String? formattedArchivedAt;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final archivedByName = member.archivedByUser?['name'] as String?;

    return Container(
      width: double.infinity,
      padding: AppDimensions.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.infoBgSubtle,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.archive_outlined, color: AppColors.info, size: 20),
          const SizedBox(width: AppDimensions.spaceMD),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fidèle archivé',
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.info,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (formattedArchivedAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Le $formattedArchivedAt',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.info,
                    ),
                  ),
                ],
                if (archivedByName != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Par : $archivedByName',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.info,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchiveButton extends StatelessWidget {
  const _ArchiveButton({required this.onPressed, this.isLoading = false});

  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.warningBgSubtle,
          side: BorderSide(color: AppColors.warning.withValues(alpha: 0.5)),
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusInput,
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        icon: isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.warning,
                ),
              )
            : const Icon(Icons.archive_outlined, color: AppColors.warning, size: 18),
        label: Text(
          isLoading ? 'Archivage…' : 'Archiver ce fidèle',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.warning,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}

class _RestoreButton extends StatelessWidget {
  const _RestoreButton({required this.onPressed, this.isLoading = false});

  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.success,
          foregroundColor: AppColors.textOnDarkPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusInput,
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        icon: isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.textOnDarkPrimary,
                ),
              )
            : const Icon(Icons.restore_rounded, size: 18),
        label: Text(
          isLoading ? 'Restauration…' : 'Restaurer ce fidèle',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textOnDarkPrimary,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}

class _ArchiveConfirmDialog extends StatefulWidget {
  const _ArchiveConfirmDialog();

  @override
  State<_ArchiveConfirmDialog> createState() => _ArchiveConfirmDialogState();
}

class _ArchiveConfirmDialogState extends State<_ArchiveConfirmDialog> {
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceLight,
      shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusCard),
      scrollable: true,
      title: Text(
        'Archiver ce fidèle ?',
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.textPrimary,
            ),
      ),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Le fidèle sera archivé mais ses données seront conservées. '
              'Il pourra être restauré ultérieurement.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            TextField(
              controller: _reasonController,
              decoration: InputDecoration(
                labelText: 'Motif (optionnel)',
                border: OutlineInputBorder(
                  borderRadius: AppDimensions.borderRadiusInput,
                ),
              ),
              maxLength: 500,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop((confirmed: false, reason: null)),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () {
            final text = _reasonController.text.trim();
            Navigator.of(context).pop((
              confirmed: true,
              reason: text.isEmpty ? null : text,
            ));
          },
          child: Text(
            'Archiver',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
    );
  }
}

