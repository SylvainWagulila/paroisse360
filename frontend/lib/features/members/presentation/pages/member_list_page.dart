import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/member_model.dart';
import '../providers/member_providers.dart';
import '../state/member_state.dart';
import '../widgets/member_filter_sheet.dart';
import '../widgets/member_list_widgets.dart';

/// Écran de liste paginée des membres.
///
/// - Pull-to-refresh.
/// - Recherche avec debounce.
/// - Filtres via BottomSheet.
/// - Pagination infinie (chargement de la page suivante au scroll).
/// - Bouton FAB de création conditionnel à la permission `members.create`.
class MemberListPage extends ConsumerStatefulWidget {
  const MemberListPage({super.key});

  @override
  ConsumerState<MemberListPage> createState() => _MemberListPageState();
}

class _MemberListPageState extends ConsumerState<MemberListPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(memberListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canView = user?.hasPermission('members.view') ?? false;
    final canCreate = user?.hasPermission('members.create') ?? false;
    final textTheme = Theme.of(context).textTheme;

    if (!canView) {
      return Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: AppColors.screenBackgroundGradient,
          ),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.space2XL),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 56,
                      color: AppColors.textOnDarkSecondary,
                    ),
                    const SizedBox(height: AppDimensions.spaceLG),
                    Text(
                      'Accès non autorisé',
                      style: textTheme.titleLarge?.copyWith(
                        color: AppColors.textOnDarkPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceSM),
                    Text(
                      'Vous n\'avez pas la permission de consulter les fidèles.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textOnDarkSecondary,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceXL),
                    ElevatedButton.icon(
                      onPressed: () => context.go(AppRoutes.dashboard),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Retour au tableau de bord'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final listState = ref.watch(memberListProvider);

    final hasFilters = listState.params.gender != null ||
        listState.params.status != 'active';

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppColors.screenBackgroundGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ── Barre supérieure ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spaceLG,
                  AppDimensions.spaceMD,
                  AppDimensions.spaceLG,
                  AppDimensions.spaceSM,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Fidèles',
                            style: textTheme.displayLarge?.copyWith(
                              fontSize: 24,
                              color: AppColors.textOnDarkPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (!listState.isLoading && listState.error == null)
                            Text(
                              '${listState.total} membre${listState.total != 1 ? "s" : ""}',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textOnDarkSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Bouton retour au dashboard
                    IconButton(
                      onPressed: () => context.go(AppRoutes.dashboard),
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
                  ],
                ),
              ),

              // ── Recherche + filtres ───────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spaceLG,
                  AppDimensions.spaceSM,
                  AppDimensions.spaceLG,
                  AppDimensions.spaceMD,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _SearchField(
                        controller: _searchController,
                        onChanged: (q) => ref
                            .read(memberListProvider.notifier)
                            .searchWithDebounce(q),
                        onClear: () {
                          _searchController.clear();
                          ref
                              .read(memberListProvider.notifier)
                              .searchWithDebounce('');
                        },
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spaceSM),
                    _FilterButton(
                      hasActiveFilters: hasFilters,
                      onTap: () => _showFilterSheet(context, listState.params),
                    ),
                  ],
                ),
              ),

              // ── Corps (feuille blanche) ───────────────────────────────────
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
                  child: _buildBody(context, listState, canCreate),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => context.go(AppRoutes.memberCreate),
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textOnDarkPrimary,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Ajouter'),
            )
          : null,
    );
  }

  Widget _buildBody(
    BuildContext context,
    MemberListState listState,
    bool canCreate,
  ) {
    if (listState.isLoading && listState.members.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (listState.error != null && listState.members.isEmpty) {
      return MemberListError(
        message: listState.error!,
        onRetry: () => ref.read(memberListProvider.notifier).refresh(),
      );
    }

    if (listState.isEmpty) {
      final isFiltered = listState.params.search != null ||
          listState.params.gender != null ||
          listState.params.status != 'active';

      return MemberListEmpty(
        isFiltered: isFiltered,
        onReset: () {
          _searchController.clear();
          ref
              .read(memberListProvider.notifier)
              .applyParams(const MemberListParams());
        },
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        await ref.read(memberListProvider.notifier).refresh();
      },
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.only(
          top: AppDimensions.spaceLG,
          bottom: 100,
        ),
        itemCount: listState.members.length +
            (listState.isLoadingMore || listState.loadMoreError != null ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == listState.members.length) {
            return MemberLoadMoreIndicator(error: listState.loadMoreError);
          }

          final member = listState.members[index];
          return MemberListCard(
            member: member,
            onTap: () => context.go(AppRoutes.memberDetail(member.id)),
          );
        },
      ),
    );
  }

  void _showFilterSheet(BuildContext context, MemberListParams params) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MemberFilterSheet(
        initialParams: params,
        onApply: (newParams) {
          ref.read(memberListProvider.notifier).applyParams(newParams);
        },
      ),
    );
  }
}

// ─── Widgets internes ─────────────────────────────────────────────────────────

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textOnDarkPrimary,
          ),
      decoration: InputDecoration(
        hintText: 'Rechercher un fidèle…',
        hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textOnDarkMuted,
            ),
        filled: true,
        fillColor: AppColors.surfaceGlass,
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.textOnDarkMuted,
          size: 20,
        ),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                onPressed: onClear,
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.textOnDarkMuted,
                  size: 18,
                ),
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusInput,
          borderSide: const BorderSide(color: AppColors.borderGlass),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusInput,
          borderSide: const BorderSide(color: AppColors.borderGlass),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusInput,
          borderSide: const BorderSide(
            color: AppColors.borderFocus,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.hasActiveFilters, required this.onTap});

  final bool hasActiveFilters;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: onTap,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surfaceGlass,
            side: const BorderSide(color: AppColors.borderGlass),
            minimumSize: const Size(48, 48),
          ),
          icon: const Icon(
            Icons.tune_rounded,
            color: AppColors.textOnDarkPrimary,
            size: 20,
          ),
        ),
        if (hasActiveFilters)
          Positioned(
            top: 6,
            right: 6,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}

