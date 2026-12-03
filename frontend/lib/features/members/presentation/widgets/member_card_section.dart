import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/member_model.dart';
import '../providers/member_providers.dart';

/// Section de génération, ouverture et partage de la carte de membre PDF.
///
/// Visible uniquement si l'utilisateur possède `members.view` (même permission
/// que `GET /api/v1/members/{member}/card/pdf`).
class MemberCardSection extends ConsumerWidget {
  const MemberCardSection({
    super.key,
    required this.member,
    required this.canView,
  });

  final MemberModel member;
  final bool canView;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!canView) {
      return const SizedBox.shrink();
    }

    final cardState = ref.watch(memberCardPdfProvider(member.id));
    final textTheme = Theme.of(context).textTheme;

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
                Icons.badge_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppDimensions.spaceSM),
              Expanded(
                child: Text(
                  'Carte de membre PDF',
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
            'Format carte (85,6 × 54 mm) avec QR code de vérification sécurisé.',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          if (member.isArchived) ...[
            const SizedBox(height: AppDimensions.spaceSM),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppDimensions.spaceSM),
              decoration: BoxDecoration(
                color: AppColors.infoBgSubtle,
                borderRadius: AppDimensions.borderRadiusCard,
              ),
              child: Text(
                'Ce fidèle est archivé : la carte générée mentionnera le statut « Archivé ».',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.info,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (cardState.error != null) ...[
            const SizedBox(height: AppDimensions.spaceMD),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppDimensions.spaceSM),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.08),
                borderRadius: AppDimensions.borderRadiusCard,
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: AppDimensions.spaceSM),
                  Expanded(
                    child: Text(
                      cardState.error!,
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
          if (cardState.savedCard != null) ...[
            const SizedBox(height: AppDimensions.spaceMD),
            Container(
              width: double.infinity,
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
                      const Icon(
                        Icons.picture_as_pdf_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppDimensions.spaceSM),
                      Expanded(
                        child: Text(
                          cardState.savedCard!.fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelLarge?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${(cardState.savedCard!.sizeBytes / 1024).toStringAsFixed(0)} Ko',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.spaceMD),
                  Wrap(
                    spacing: AppDimensions.spaceSM,
                    runSpacing: AppDimensions.spaceSM,
                    children: [
                      FilledButton.icon(
                        onPressed: cardState.isBusy
                            ? null
                            : () => ref
                                .read(memberCardPdfProvider(member.id).notifier)
                                .openCard(),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textOnDarkPrimary,
                        ),
                        icon: cardState.isOpening
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.textOnDarkPrimary,
                                ),
                              )
                            : const Icon(Icons.open_in_new_rounded, size: 18),
                        label: const Text('Ouvrir'),
                      ),
                      OutlinedButton.icon(
                        onPressed: cardState.isBusy
                            ? null
                            : () => ref
                                .read(memberCardPdfProvider(member.id).notifier)
                                .shareCard(memberName: member.fullName),
                        icon: cardState.isSharing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              )
                            : const Icon(Icons.share_outlined, size: 18),
                        label: const Text('Partager / Enregistrer'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppDimensions.spaceMD),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: cardState.isBusy
                  ? null
                  : () => ref
                      .read(memberCardPdfProvider(member.id).notifier)
                      .generate(memberNumber: member.memberNumber),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textOnDarkPrimary,
                padding: const EdgeInsets.symmetric(
                  vertical: AppDimensions.spaceMD,
                ),
              ),
              icon: cardState.isGenerating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.textOnDarkPrimary,
                      ),
                    )
                  : const Icon(Icons.badge_outlined, size: 18),
              label: Text(
                cardState.isGenerating
                    ? 'Génération en cours...'
                    : 'Générer la carte de membre',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

