import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/member_model.dart';
import '../providers/member_providers.dart';
import '../state/member_state.dart';

/// Section de gestion de la photo d'un fidèle (ajout, prévisualisation,
/// remplacement et suppression), visible uniquement avec `members.update`.
class MemberPhotoSection extends ConsumerWidget {
  const MemberPhotoSection({
    super.key,
    required this.member,
    required this.canUpdate,
  });

  final MemberModel member;
  final bool canUpdate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!canUpdate) {
      return const SizedBox.shrink();
    }

    final photoState = ref.watch(memberPhotoActionProvider(member.id));
    final textTheme = Theme.of(context).textTheme;

    ref.listen<MemberPhotoActionState>(
      memberPhotoActionProvider(member.id),
      (prev, next) {
        if (next.successMessage != null &&
            next.successMessage != prev?.successMessage &&
            context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(next.successMessage!),
              backgroundColor: AppColors.primary,
            ),
          );
        }
      },
    );

    return Container(
      width: double.infinity,
      padding: AppDimensions.cardPadding,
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
            children: [
              const Icon(
                Icons.photo_camera_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppDimensions.spaceSM),
              Expanded(
                child: Text(
                  'Photo du fidèle',
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceXS),
          Text(
            'Formats acceptés : JPEG, PNG, WebP (max 5 Mo).',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          if (photoState.error != null) ...[
            const SizedBox(height: AppDimensions.spaceMD),
            _ErrorBanner(message: photoState.error!),
          ],
          if (photoState.preview != null) ...[
            const SizedBox(height: AppDimensions.spaceMD),
            _PreviewCard(
              photoState: photoState,
              onConfirm: () => ref
                  .read(memberPhotoActionProvider(member.id).notifier)
                  .uploadPreview(),
              onCancel: () => ref
                  .read(memberPhotoActionProvider(member.id).notifier)
                  .cancelPreview(),
            ),
          ] else ...[
            const SizedBox(height: AppDimensions.spaceMD),
            Wrap(
              spacing: AppDimensions.spaceSM,
              runSpacing: AppDimensions.spaceSM,
              children: [
                FilledButton.icon(
                  onPressed: photoState.isBusy
                      ? null
                      : () => ref
                          .read(memberPhotoActionProvider(member.id).notifier)
                          .pickFromGallery(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textOnDarkPrimary,
                  ),
                  icon: photoState.isPicking
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textOnDarkPrimary,
                          ),
                        )
                      : Icon(
                          member.hasPhoto
                              ? Icons.swap_horiz_rounded
                              : Icons.add_a_photo_outlined,
                          size: 18,
                        ),
                  label: Text(
                    member.hasPhoto
                        ? 'Remplacer la photo'
                        : 'Ajouter une photo',
                  ),
                ),
                if (member.hasPhoto)
                  OutlinedButton.icon(
                    onPressed: photoState.isBusy
                        ? null
                        : () => _confirmDelete(context, ref),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                    ),
                    icon: photoState.isDeleting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.error,
                            ),
                          )
                        : const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Supprimer'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: AppDimensions.borderRadiusCard,
        ),
        title: Text(
          'Supprimer la photo ?',
          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'La photo actuelle de ${member.fullName} sera supprimée définitivement. La fiche du fidèle sera conservée.',
          style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await ref
        .read(memberPhotoActionProvider(member.id).notifier)
        .deletePhoto();
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.photoState,
    required this.onConfirm,
    required this.onCancel,
  });

  final MemberPhotoActionState photoState;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final preview = photoState.preview!;
    final textTheme = Theme.of(context).textTheme;
    final sizeLabel = _formatSize(preview.sizeBytes);

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spaceMD),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.borderLightSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  preview.bytes,
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: AppDimensions.spaceMD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aperçu avant envoi',
                      style: textTheme.labelLarge?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      preview.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      sizeLabel,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: photoState.isUploading ? null : onCancel,
                  child: const Text('Annuler'),
                ),
              ),
              const SizedBox(width: AppDimensions.spaceSM),
              Expanded(
                child: FilledButton(
                  onPressed: photoState.isUploading ? null : onConfirm,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textOnDarkPrimary,
                  ),
                  child: photoState.isUploading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textOnDarkPrimary,
                          ),
                        )
                      : const Text('Enregistrer'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes o';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} Ko';
    return '${(kb / 1024).toStringAsFixed(2)} Mo';
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spaceSM),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: AppDimensions.borderRadiusCard,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, size: 16, color: AppColors.error),
          const SizedBox(width: AppDimensions.spaceSM),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

