import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/models/event_model.dart';
import '../providers/event_providers.dart';
import '../state/event_state.dart';
import '../widgets/event_filter_sheet.dart';
import '../widgets/event_list_widgets.dart';

/// Écran de liste paginée des événements paroissiaux.
///
/// - Pull-to-refresh.
/// - Recherche textuelle debouncée (titre / lieu).
/// - Filtres rapides par statut + feuille complète de filtres et tri.
/// - Pagination infinie au scroll.
/// - Création conditionnelle à la permission `events.create`.
class EventListPage extends ConsumerStatefulWidget {
  const EventListPage({super.key});

  @override
  ConsumerState<EventListPage> createState() => _EventListPageState();
}

class _EventListPageState extends ConsumerState<EventListPage> {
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
      ref.read(eventListProvider.notifier).loadMore();
    }
  }

  void _resetAllFilters() {
    _searchController.clear();
    ref.read(eventListProvider.notifier).applyParams(const EventListParams());
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final canView = user?.hasPermission('events.view') ?? false;
    final canCreate = user?.hasPermission('events.create') ?? false;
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
                      'Vous n\'avez pas la permission de consulter les événements.',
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

    final listState = ref.watch(eventListProvider);
    final hasFilters = listState.params.hasActiveFilters;
    final hasSearchOrFilters =
        hasFilters || (listState.params.search?.isNotEmpty ?? false);

    return Scaffold(
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => context.go(AppRoutes.eventCreate),
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.primaryDark,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Nouvel événement',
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
                    const SizedBox(width: AppDimensions.spaceMD),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Événements',
                            style: textTheme.displayLarge?.copyWith(
                              fontSize: 24,
                              color: AppColors.textOnDarkPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (!listState.isLoading && listState.error == null)
                            Text(
                              '${listState.total} événement${listState.total != 1 ? "s" : ""}',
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
                            final updated = await EventFilterSheet.show(
                              context,
                              listState.params,
                            );
                            if (updated != null && mounted) {
                              ref
                                  .read(eventListProvider.notifier)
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
                    ref
                        .read(eventListProvider.notifier)
                        .searchWithDebounce(value);
                  },
                  style: const TextStyle(color: AppColors.textOnDarkPrimary),
                  decoration: InputDecoration(
                    hintText: 'Rechercher par titre ou lieu…',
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
                              ref
                                  .read(eventListProvider.notifier)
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

              // ── Filtres rapides par statut ────────────────────────────────
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.spaceLG,
                  ),
                  children: [
                    _QuickStatusChip(
                      label: 'Tous',
                      selected: listState.params.status == null,
                      onTap: () => ref
                          .read(eventListProvider.notifier)
                          .applyParams(
                            listState.params.copyWith(clearStatus: true),
                          ),
                    ),
                    for (final status in EventStatus.all)
                      _QuickStatusChip(
                        label: EventStatus.labelOf(status),
                        selected: listState.params.status == status,
                        onTap: () => ref
                            .read(eventListProvider.notifier)
                            .applyParams(
                              listState.params.copyWith(status: status),
                            ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.spaceMD),

              // ── Feuille claire de résultats ───────────────────────────────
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
                    child: _buildBody(listState, hasSearchOrFilters),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(EventListState listState, bool hasSearchOrFilters) {
    if (listState.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (listState.error != null) {
      return EventListError(
        message: listState.error!,
        onRetry: () => ref.read(eventListProvider.notifier).load(),
      );
    }

    if (listState.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ref.read(eventListProvider.notifier).refresh(),
        color: AppColors.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: 420,
              child: EventListEmpty(
                hasFilters: hasSearchOrFilters,
                onReset: hasSearchOrFilters ? _resetAllFilters : null,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(eventListProvider.notifier).refresh(),
      color: AppColors.primary,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(
          top: AppDimensions.spaceLG,
          bottom: 96,
        ),
        itemCount:
            listState.events.length +
            (listState.isLoadingMore || listState.loadMoreError != null ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= listState.events.length) {
            if (listState.loadMoreError != null) {
              return Padding(
                padding: const EdgeInsets.all(AppDimensions.spaceLG),
                child: Center(
                  child: TextButton.icon(
                    onPressed: () =>
                        ref.read(eventListProvider.notifier).loadMore(),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(listState.loadMoreError!),
                  ),
                ),
              );
            }
            return const EventListLoadMoreIndicator();
          }

          final event = listState.events[index];
          return EventListCard(
            event: event,
            onTap: () => context.go(AppRoutes.eventDetail(event.id)),
          );
        },
      ),
    );
  }
}

class _QuickStatusChip extends StatelessWidget {
  const _QuickStatusChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(right: AppDimensions.spaceSM),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spaceMD,
            vertical: AppDimensions.spaceSM,
          ),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.accent
                : AppColors.surfaceGlass.withValues(alpha: 0.7),
            borderRadius: AppDimensions.borderRadiusPill,
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.borderGlass,
            ),
          ),
          child: Text(
            label,
            style: textTheme.labelMedium?.copyWith(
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

