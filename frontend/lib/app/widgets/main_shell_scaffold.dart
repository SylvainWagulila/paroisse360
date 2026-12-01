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
    required this.icon,
    required this.activeIcon,
    required this.itemKey,
  });

  final int branchIndex;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Key itemKey;
}

/// Coquille principale de navigation (Phase 9A) affichant la barre inférieure
/// persistante sur les 4 destinations principales : Accueil, Membres, Activités
/// et Finances.
class MainShellScaffold extends ConsumerWidget {
  const MainShellScaffold({
    super.key,
    required this.navigationShell,
  });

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
    final canViewFinances = (user?.hasPermission('contributions.view') ?? false) ||
        (user?.hasPermission('expenses.view') ?? false);

    final destinations = <ParoisseNavDestination>[
      const ParoisseNavDestination(
        branchIndex: 0,
        label: 'Accueil',
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        itemKey: navHomeKey,
      ),
      if (canViewMembers)
        const ParoisseNavDestination(
          branchIndex: 1,
          label: 'Membres',
          icon: Icons.people_alt_outlined,
          activeIcon: Icons.people_alt_rounded,
          itemKey: navMembersKey,
        ),
      if (canViewEvents)
        const ParoisseNavDestination(
          branchIndex: 2,
          label: 'Activités',
          icon: Icons.event_available_outlined,
          activeIcon: Icons.event_available_rounded,
          itemKey: navEventsKey,
        ),
      if (canViewFinances)
        const ParoisseNavDestination(
          branchIndex: 3,
          label: 'Finances',
          icon: Icons.account_balance_wallet_outlined,
          activeIcon: Icons.account_balance_wallet_rounded,
          itemKey: navFinancesKey,
        ),
    ];

    return Scaffold(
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
    );
  }
}

/// Barre de navigation inférieure conforme au Design System Paroisse360.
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
        color: AppColors.background,
        border: Border(
          top: BorderSide(color: AppColors.borderGlass, width: 1.0),
        ),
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
              vertical: 6.0,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isActive ? destination.activeIcon : destination.icon,
                  size: 22,
                  color: color,
                ),
                const SizedBox(height: 3),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 12,
                        fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                        color: color,
                        height: 1.15,
                      ),
                ),
                const SizedBox(height: 3),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 4,
                  height: 4,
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

