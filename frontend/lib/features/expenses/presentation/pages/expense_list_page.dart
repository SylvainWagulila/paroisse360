import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/expense_model.dart';
import '../providers/expense_providers.dart';
import '../widgets/expense_filter_sheet.dart';
import '../widgets/expense_list_widgets.dart';

/// Écran de liste paginée des dépenses paroissiales.
///
/// - Pull-to-refresh.
/// - Recherche textuelle debouncée (référence, libellé, description, événement).
/// - Filtres rapides par statut / devise + feuille complète de filtres et tri.
/// - Pagination infinie au scroll.
/// - Création conditionnelle à la permission `expenses.create`.
class ExpenseListPage extends ConsumerStatefulWidget {
  const ExpenseListPage({super.key});

  @override
  ConsumerState<ExpenseListPage> createState() => _ExpenseListPageState();
}

class _ExpenseListPageState extends ConsumerState<ExpenseListPage> {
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
      ref.read(expenseListProvider.notifier).loadMore();
    }
  }

  void _resetAllFilters() {
    _searchController.clear();
    ref
        .read(expenseListProvider.notifier)
        .applyParams(const ExpenseListParams());
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canView = user?.hasPermission('expenses.view') ?? false;
    final canCreate = user?.hasPermission('expenses.create') ?? false;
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
                      'Vous n\'avez pas la permission de consulter les dépenses.',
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

    final listState = ref.watch(expenseListProvider);
    final categories = ref.watch(availableExpenseCategoriesProvider);
    final currencies = ref.watch(availableExpenseCurrenciesProvider);
    final hasFilters = listState.params.hasActiveFilters;
    final hasSearchOrFilters =
        hasFilters || (listState.params.search?.isNotEmpty ?? false);

    return Scaffold(
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => context.go(AppRoutes.expenseCreate),
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.primaryDark,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Nouvelle dépense',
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
                            'Dépenses',
                            style: textTheme.displayLarge?.copyWith(
                              fontSize: 24,
                              color: AppColors.textOnDarkPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (!listState.isLoading && listState.error == null)
                            Text(
                              '${listState.total} dépense${listState.total != 1 ? "s" : ""}',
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
                            final updated = await ExpenseFilterSheet.show(
                              context,
                              listState.params,
                              categories: categories,
                              currencies: currencies,
                            );
                            if (updated != null && mounted) {
                              ref
                                  .read(expenseListProvider.notifier)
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
                        .read(expenseListProvider.notifier)
                        .searchWithDebounce(value);
                  },
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textOnDarkPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Référence, libellé, description ou événement…',
                    hintStyle: textTheme.bodyMedium?.copyWith(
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
                                  .read(expenseListProvider.notifier)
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
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusInput,
                      ),
                      borderSide: const BorderSide(
                        color: AppColors.borderGlass,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusInput,
                      ),
                      borderSide: const BorderSide(
                        color: AppColors.borderGlass,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusInput,
                      ),
                      borderSide: const BorderSide(
                        color: AppColors.borderFocus,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),

              // ── Filtres rapides ───────────────────────────────────────────
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.spaceLG,
                  0,
                  AppDimensions.spaceLG,
                  AppDimensions.spaceMD,
                ),
                child: Row(
                  children: [
                    _QuickFilterChip(
                      label: 'Toutes',
                      selected: listState.params.status == null,
                      onTap: () => ref
                          .read(expenseListProvider.notifier)
                          .applyParams(
                            listState.params.copyWith(clearStatus: true),
                          ),
                    ),
                    const SizedBox(width: AppDimensions.spaceSM),
                    _QuickFilterChip(
                      label: 'Actives',
                      selected: listState.params.status == ExpenseStatus.active,
                      onTap: () => ref
                          .read(expenseListProvider.notifier)
                          .applyParams(
                            listState.params.copyWith(
                              status: ExpenseStatus.active,
                            ),
                          ),
                    ),
                    const SizedBox(width: AppDimensions.spaceSM),
                    _QuickFilterChip(
                      label: 'Annulées',
                      selected:
                          listState.params.status == ExpenseStatus.cancelled,
                      onTap: () => ref
                          .read(expenseListProvider.notifier)
                          .applyParams(
                            listState.params.copyWith(
                              status: ExpenseStatus.cancelled,
                            ),
                          ),
                    ),
                    for (final cur in currencies) ...[
                      const SizedBox(width: AppDimensions.spaceSM),
                      _QuickFilterChip(
                        label: cur.code,
                        selected: listState.params.currencyCode == cur.code,
                        onTap: () {
                          final isSelected =
                              listState.params.currencyCode == cur.code;
                          ref
                              .read(expenseListProvider.notifier)
                              .applyParams(
                                listState.params.copyWith(
                                  currencyCode: isSelected ? null : cur.code,
                                  clearCurrencyCode: isSelected,
                                ),
                              );
                        },
                      ),
                    ],
                  ],
                ),
              ),

              // ── Feuille claire avec liste paginée ─────────────────────────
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
                    child: _buildBody(
                      listState: listState,
                      hasSearchOrFilters: hasSearchOrFilters,
                      canCreate: canCreate,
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

  Widget _buildBody({
    required dynamic listState,
    required bool hasSearchOrFilters,
    required bool canCreate,
  }) {
    if (listState.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (listState.error != null) {
      return RefreshIndicator(
        onRefresh: () => ref.read(expenseListProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: 400,
              child: ExpenseListError(
                message: listState.error!,
                onRetry: () => ref.read(expenseListProvider.notifier).load(),
              ),
            ),
          ],
        ),
      );
    }

    if (listState.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ref.read(expenseListProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: 420,
              child: ExpenseListEmpty(
                hasFilters: hasSearchOrFilters,
                onResetFilters: hasSearchOrFilters ? _resetAllFilters : null,
                onCreateExpense: canCreate
                    ? () => context.go(AppRoutes.expenseCreate)
                    : null,
              ),
            ),
          ],
        ),
      );
    }

    final items = listState.expenses as List<ExpenseModel>;
    final showFooter = listState.isLoadingMore || listState.loadMoreError != null;

    return RefreshIndicator(
      onRefresh: () => ref.read(expenseListProvider.notifier).refresh(),
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(
          top: AppDimensions.spaceLG,
          bottom: 96,
        ),
        itemCount: items.length + (showFooter ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= items.length) {
            return ExpenseLoadMoreFooter(
              isLoadingMore: listState.isLoadingMore,
              error: listState.loadMoreError,
              onRetry: () => ref.read(expenseListProvider.notifier).loadMore(),
            );
          }
          final expense = items[index];
          return ExpenseListCard(
            expense: expense,
            onTap: () => context.go(AppRoutes.expenseDetail(expense.id)),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceMD,
          vertical: AppDimensions.spaceXS + 2,
        ),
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
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

