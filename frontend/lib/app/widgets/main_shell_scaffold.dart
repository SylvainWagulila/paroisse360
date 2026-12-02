import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';

/// Élément de navigation principale associé à une branche du [StatefulNavigationShell].
@immutable
class ParoisseNavDestination {
  const ParoisseNavDestination({
    required this.branchIndex,
    required this.label,
    required this.itemKey,
  });

  final int branchIndex;
  final String label;
  final Key itemKey;
}

/// Coquille principale de navigation (Phase 9A / 9C) affichant la barre
/// inférieure purement typographique sur les 4 destinations principales :
/// Accueil, Membres, Activités et Finances.
class MainShellScaffold extends ConsumerWidget {
  const MainShellScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const Key bottomNavKey = Key('paroisse_bottom_nav');
  static const Key navHomeKey = Key('nav_item_home');
  static const Key navMembersKey = Key('nav_item_members');
  static const Key navEventsKey = Key('nav_item_events');
  static const Key navFinancesKey = Key('nav_item_finances');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;

    final canViewMembers = user?.hasPermission('members.view') ?? false;
    final canViewEvents = user?.hasPermission('events.view') ?? false;
    final canViewFinances =
        (user?.hasPermission('contributions.view') ?? false) ||
        (user?.hasPermission('expenses.view') ?? false) ||
        (user?.hasPermission('reports.financial.export') ?? false);

    final destinations = <ParoisseNavDestination>[
      const ParoisseNavDestination(
        branchIndex: 0,
        label: 'Accueil',
        itemKey: navHomeKey,
      ),
      if (canViewMembers)
        const ParoisseNavDestination(
          branchIndex: 1,
          label: 'Membres',
          itemKey: navMembersKey,
        ),
      if (canViewEvents)
        const ParoisseNavDestination(
          branchIndex: 2,
          label: 'Activités',
          itemKey: navEventsKey,
        ),
      if (canViewFinances)
        const ParoisseNavDestination(
          branchIndex: 3,
          label: 'Finances',
          itemKey: navFinancesKey,
        ),
    ];

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: AppColors.screenBackgroundGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: navigationShell,
        bottomNavigationBar: ParoisseBottomNav(
          key: bottomNavKey,
          destinations: destinations,
          currentBranchIndex: navigationShell.currentIndex,
          onSelectBranch: (branchIndex) {
            navigationShell.goBranch(
              branchIndex,
              initialLocation: branchIndex == navigationShell.currentIndex,
            );
          },
        ),
      ),
    );
  }
}

/// Barre de navigation inférieure purement typographique conforme au Design
/// System Paroisse360.
class ParoisseBottomNav extends StatelessWidget {
  const ParoisseBottomNav({
    super.key,
    required this.destinations,
    required this.currentBranchIndex,
    required this.onSelectBranch,
  });

  final List<ParoisseNavDestination> destinations;
  final int currentBranchIndex;
  final ValueChanged<int> onSelectBranch;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: AppColors.screenBackgroundGradient,
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AppDimensions.bottomNavHeight,
          child: Row(
            children: [
              for (final dest in destinations)
                Expanded(
                  child: _BottomNavItem(
                    key: dest.itemKey,
                    destination: dest,
                    isActive: dest.branchIndex == currentBranchIndex,
                    onTap: () => onSelectBranch(dest.branchIndex),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    super.key,
    required this.destination,
    required this.isActive,
    required this.onTap,
  });

  final ParoisseNavDestination destination;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? AppColors.textOnDarkPrimary
        : AppColors.textOnDarkSecondary;

    return Semantics(
      selected: isActive,
      button: true,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppDimensions.borderRadiusInput,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppDimensions.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceXS,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 14,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                    color: color,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 4.5,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.textOnDarkPrimary
                        : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
