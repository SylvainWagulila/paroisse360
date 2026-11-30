import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../shared/widgets/paroisse_brand_mark.dart';
import '../../../../shared/widgets/paroisse_glass_card.dart';
import '../../../../shared/widgets/paroisse_message_banner.dart';
import '../../../../shared/widgets/paroisse_primary_button.dart';
import '../providers/auth_providers.dart';

/// Écran de vérification de session (`/auth/me`) ou d'erreur réseau.
class SessionCheckPage extends ConsumerWidget {
  const SessionCheckPage({super.key});

  static const Key retryButtonKey = Key('session_check_retry');
  static const Key logoutButtonKey = Key('session_check_logout');
  static const Key loadingIndicatorKey = Key('session_check_loading');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final textTheme = Theme.of(context).textTheme;
    final failure = authState.failure;
    final isLoading = authState.isInitializing;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimensions.spaceXL),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ParoisseBrandMark(tileSize: 76),
                    const SizedBox(height: AppDimensions.space2XL),
                    ParoisseGlassCard(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppDimensions.spaceXL),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isLoading) ...[
                            const SizedBox(
                              key: SessionCheckPage.loadingIndicatorKey,
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: AppColors.accent,
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spaceLG),
                            Text(
                              'Vérification de la session…',
                              textAlign: TextAlign.center,
                              style: textTheme.titleLarge?.copyWith(
                                color: AppColors.textOnDarkPrimary,
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spaceSM),
                            Text(
                              'Nous vérifions votre accès auprès du serveur.',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textOnDarkSecondary,
                              ),
                            ),
                          ] else ...[
                            ParoisseMessageBanner(
                              message:
                                  failure?.message ??
                                  'La session n’a pas pu être vérifiée.',
                              isError: true,
                              icon: Icons.cloud_off_outlined,
                            ),
                            const SizedBox(height: AppDimensions.spaceLG),
                            Text(
                              'Le serveur est peut-être indisponible. Votre session locale est conservée : réessayez ou reconnectez-vous.',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textOnDarkSecondary,
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spaceXL),
                            ParoissePrimaryButton(
                              key: SessionCheckPage.retryButtonKey,
                              label: 'Réessayer',
                              icon: Icons.refresh_rounded,
                              onPressed: () {
                                ref
                                    .read(authControllerProvider.notifier)
                                    .bootstrap();
                              },
                            ),
                            const SizedBox(height: AppDimensions.spaceSM),
                            TextButton(
                              key: SessionCheckPage.logoutButtonKey,
                              onPressed: () {
                                ref
                                    .read(authControllerProvider.notifier)
                                    .logout();
                              },
                              child: Text(
                                'Se déconnecter',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textOnDarkSecondary,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
