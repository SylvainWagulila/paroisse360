import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/contribution_model.dart';
import '../providers/contribution_providers.dart';
import '../widgets/contribution_filter_sheet.dart';
import '../widgets/contribution_list_widgets.dart';

/// Écran de liste paginée des contributions paroissiales.
///
/// - Pull-to-refresh.
/// - Recherche textuelle debouncée (référence ou fidèle).
/// - Filtres rapides par statut / devise + feuille complète de filtres et tri.
/// - Pagination infinie au scroll.
/// - Création conditionnelle à la permission `contributions.create`.
class ContributionListPage extends ConsumerStatefulWidget {
  const ContributionListPage({super.key});

  @override
  ConsumerState<ContributionListPage> createState() =>
      _ContributionListPageState();
}

class _ContributionListPageState extends ConsumerState<ContributionListPage> {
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
      ref.read(contributionListProvider.notifier).loadMore();
    }
  }

  void _resetAllFilters() {
    _searchController.clear();
    ref
        .read(contributionListProvider.notifier)
        .applyParams(const ContributionListParams());
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canView = user?.hasPermission('contributions.view') ?? false;
    final canCreate = user?.hasPermission('contributions.create') ?? false;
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
                      'Vous n\'avez pas la permission de consulter les contributions.',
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

    final listState = ref.watch(contributionListProvider);
    final hasFilters = listState.params.hasActiveFilters;
    final hasSearchOrFilters =
        hasFilters || (listState.params.search?.isNotEmpty ?? false);

    return Scaffold(
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => context.go(AppRoutes.contributionCreate),
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.primaryDark,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Nouvelle contribution',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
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
                    IconButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(AppRoutes.finances);
                        }
                      },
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Contributions',
                            style: textTheme.displayLarge?.copyWith(
                              fontSize: 24,
                              color: AppColors.textOnDarkPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (!listState.isLoading && listState.error == null)
                            Text(
                              '${listState.total} contribution${listState.total != 1 ? "s" : ""}',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textOnDarkSecondary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    Stack(
                      children: [
                        IconButton(
                          onPressed: () async {
                            final updated = await ContributionFilterSheet.show(
                              context,
                              listState.params,
                            );
                            if (updated != null && mounted) {
                              ref
                                  .read(contributionListProvider.notifier)
                                  .applyParams(updated);
                            }
                          },
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surfaceGlass,
                            side: const BorderSide(
                              color: AppColors.borderGlass,
                            ),
                          ),
                          icon: const Icon(
                            Icons.tune_rounded,
                            color: AppColors.textOnDarkPrimary,
                            size: 20,
                          ),
                        ),
                        if (hasFilters)
                          Positioned(
                            right: 8,
                            top: 8,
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
                    ),
                  ],
                ),
              ),

              // ── Barre de recherche ────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spaceLG,
                  AppDimensions.spaceXS,
                  AppDimensions.spaceLG,
                  AppDimensions.spaceSM,
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {});
                    ref
                        .read(contributionListProvider.notifier)
                        .searchWithDebounce(value);
                  },
                  style: const TextStyle(color: AppColors.textOnDarkPrimary),
                  decoration: InputDecoration(
                    hintText: 'Rechercher par référence ou fidèle…',
                    hintStyle: const TextStyle(
                      color: AppColors.textOnDarkMuted,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.textOnDarkSecondary,
                      size: 20,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                              ref
                                  .read(contributionListProvider.notifier)
                                  .searchWithDebounce('');
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              color: AppColors.textOnDarkSecondary,
                              size: 18,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surfaceInputDark,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spaceLG,
                      vertical: AppDimensions.spaceMD,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusInput,
                      borderSide: const BorderSide(
                        color: AppColors.borderGlass,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusInput,
                      borderSide: const BorderSide(
                        color: AppColors.borderFocus,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),

              // ── Filtres rapides par statut et devise ──────────────────────
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spaceLG,
                  ),
                  children: [
                    _QuickFilterChip(
                      label: 'Toutes',
                      selected:
                          listState.params.status == null &&
                          listState.params.currencyCode == null,
                      onTap: () => ref
                          .read(contributionListProvider.notifier)
                          .applyParams(
                            listState.params.copyWith(
                              clearStatus: true,
                              clearCurrencyCode: true,
                            ),
                          ),
                    ),
                    for (final status in ContributionStatus.all)
                      _QuickFilterChip(
                        label: ContributionStatus.labelOf(status),
                        selected: listState.params.status == status,
                        onTap: () => ref
                            .read(contributionListProvider.notifier)
                            .applyParams(
                              listState.params.copyWith(
                                status: listState.params.status == status
                                    ? null
                                    : status,
                                clearStatus: listState.params.status == status,
                              ),
                            ),
                      ),
                    for (final currency in ContributionCurrency.seededDefaults)
                      _QuickFilterChip(
                        label: currency.code,
                        selected:
                            listState.params.currencyCode == currency.code,
                        onTap: () => ref
                            .read(contributionListProvider.notifier)
                            .applyParams(
                              listState.params.copyWith(
                                currencyCode:
                                    listState.params.currencyCode ==
                                            currency.code
                                        ? null
                                        : currency.code,
                                clearCurrencyCode:
                                    listState.params.currencyCode ==
                                        currency.code,
                              ),
                            ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.spaceMD),

              // ── Feuille claire (liste) ────────────────────────────────────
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
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppDimensions.radiusSheet),
                    ),
                    child: _buildListBody(listState, hasSearchOrFilters, canCreate),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildListBody(
    dynamic listState,
    bool hasSearchOrFilters,
    bool canCreate,
  ) {
    if (listState.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (listState.error != null) {
      return ContributionListError(
        message: listState.error as String,
        onRetry: () => ref.read(contributionListProvider.notifier).load(),
      );
    }

    if (listState.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ref.read(contributionListProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.55,
              child: ContributionListEmpty(
                hasFilters: hasSearchOrFilters,
                onResetFilters: _resetAllFilters,
                onCreateContribution: canCreate
                    ? () => context.go(AppRoutes.contributionCreate)
                    : null,
              ),
            ),
          ],
        ),
      );
    }

    final contributions = listState.contributions as List<ContributionModel>;
    final showFooter = listState.isLoadingMore || listState.loadMoreError != null;

    return RefreshIndicator(
      onRefresh: () => ref.read(contributionListProvider.notifier).refresh(),
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(
          top: AppDimensions.spaceMD,
          bottom: 96,
        ),
        itemCount: contributions.length + (showFooter ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= contributions.length) {
            return ContributionLoadMoreFooter(
              isLoadingMore: listState.isLoadingMore as bool,
              error: listState.loadMoreError as String?,
              onRetry: () =>
                  ref.read(contributionListProvider.notifier).loadMore(),
            );
          }

          final item = contributions[index];
          return ContributionListCard(
            contribution: item,
            onTap: () => context.go(AppRoutes.contributionDetail(item.id)),
          );
        },
      ),
    );
  }
}

class _QuickFilterChip extends StatelessWidget {
  const _QuickFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppDimensions.spaceSM),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spaceMD,
            vertical: AppDimensions.spaceXS,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.accent : AppColors.surfaceGlass,
            borderRadius: AppDimensions.borderRadiusPill,
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.borderGlass,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: selected
                  ? AppColors.primaryDark
                  : AppColors.textOnDarkPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

