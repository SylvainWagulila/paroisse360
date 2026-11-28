import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../shared/widgets/paroisse_glass_card.dart';

/// Écran d'accueil technique du socle Paroisse360.
///
/// Cet écran ne contient aucune donnée métier : il confirme que l'application
/// démarre avec le thème, la navigation et la configuration réseau en place.
class FoundationPage extends StatelessWidget {
  const FoundationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Container(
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
                  AppDimensions.spaceLG,
                ),
                child: _Header(textTheme: textTheme),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.spaceLG,
                    0,
                    AppDimensions.spaceLG,
                    AppDimensions.space2XL,
                  ),
                  child: _WelcomeCard(textTheme: textTheme),
                ),
              ),
              _ConfigurationSheet(textTheme: textTheme),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.textTheme});

  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: AppDimensions.avatarSize,
          height: AppDimensions.avatarSize,
          decoration: BoxDecoration(
            color: AppColors.surfaceGlass,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.textOnDarkPrimary.withValues(alpha: 0.5),
              width: 1.5,
            ),
          ),
          child: const Icon(
            Icons.church_outlined,
            color: AppColors.textOnDarkPrimary,
            size: 22,
          ),
        ),
        const SizedBox(width: AppDimensions.spaceMD),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Paroisse360',
                style: textTheme.headlineMedium,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                'Gestion paroissiale',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textOnDarkSecondary,
                ),
              ),
            ],
          ),
        ),
        _StatusPill(label: AppConfig.environment),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceMD,
        vertical: AppDimensions.spaceSM,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceGlass,
        borderRadius: AppDimensions.borderRadiusPill,
        border: Border.all(color: AppColors.borderGlass),
      ),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppColors.textOnDarkSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.textTheme});

  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return ParoisseGlassCard(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spaceXL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.16),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.45),
              ),
            ),
            child: const Icon(
              Icons.foundation_outlined,
              color: AppColors.accent,
              size: 24,
            ),
          ),
          const SizedBox(height: AppDimensions.spaceLG),
          Text(
            'Socle technique initialisé',
            style: textTheme.headlineMedium?.copyWith(fontSize: 20),
          ),
          const SizedBox(height: AppDimensions.spaceSM),
          Text(
            'L\'application mobile est prête à accueillir les modules métier '
            'du MVP : authentification, fidèles, événements, contributions, '
            'dépenses, tableau de bord et rapports.',
            style: textTheme.bodyLarge?.copyWith(
              color: AppColors.textOnDarkSecondary,
            ),
          ),
          const SizedBox(height: AppDimensions.spaceLG),
          Wrap(
            spacing: AppDimensions.spaceSM,
            runSpacing: AppDimensions.spaceSM,
            children: const [
              _TechChip(label: 'Riverpod'),
              _TechChip(label: 'GoRouter'),
              _TechChip(label: 'Dio'),
              _TechChip(label: 'Material 3'),
            ],
          ),
        ],
      ),
    );
  }
}

class _TechChip extends StatelessWidget {
  const _TechChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceMD,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceGlassElevated,
        borderRadius: AppDimensions.borderRadiusPill,
        border: Border.all(color: AppColors.borderGlass),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppColors.textOnDarkPrimary,
        ),
      ),
    );
  }
}

class _ConfigurationSheet extends StatelessWidget {
  const _ConfigurationSheet({required this.textTheme});

  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spaceXL,
        AppDimensions.spaceXL,
        AppDimensions.spaceXL,
        AppDimensions.spaceXL,
      ),
      decoration: const BoxDecoration(
        gradient: AppColors.lightSheetGradient,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusSheet),
        ),
        boxShadow: AppDimensions.floatingSheetShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Configuration active', style: textTheme.titleLarge),
          const SizedBox(height: AppDimensions.spaceSM),
          Text(
            'Le socle est opérationnel. Les écrans métier seront ajoutés '
            'progressivement, sans données fictives dans les flux finaux.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppDimensions.spaceLG),
          _ConfigRow(
            icon: Icons.dns_outlined,
            label: 'Environnement',
            value: AppConfig.environment,
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          _ConfigRow(
            icon: Icons.link_rounded,
            label: 'API',
            value: AppConfig.apiBaseUrl,
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          const _ConfigRow(
            icon: Icons.palette_outlined,
            label: 'Design System',
            value: 'Paroisse360 v1.0',
          ),
        ],
      ),
    );
  }
}

class _ConfigRow extends StatelessWidget {
  const _ConfigRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.surfaceLightCard,
            borderRadius: BorderRadius.circular(AppDimensions.radiusTooltip),
            border: Border.all(color: AppColors.borderLightSubtle),
          ),
          child: Icon(icon, size: 18, color: AppColors.textSecondary),
        ),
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
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
