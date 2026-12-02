import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../contributions/data/models/contribution_model.dart';
import '../../../events/data/models/event_model.dart';
import '../../../expenses/data/models/expense_model.dart';
import '../../data/models/dashboard_model.dart';

/// Élément d'action rapide permissionné.
@immutable
class DashboardQuickActionItem {
  const DashboardQuickActionItem({
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;
}

/// Rangée horizontale d'actions rapides.
class DashboardQuickActionsSection extends StatelessWidget {
  const DashboardQuickActionsSection({
    super.key,
    required this.actions,
  });

  final List<DashboardQuickActionItem> actions;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(title: 'Actions rapides'),
        const SizedBox(height: AppDimensions.spaceSM),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: actions.length,
            separatorBuilder: (_, _) =>
                const SizedBox(width: AppDimensions.spaceSM),
            itemBuilder: (context, index) {
              final item = actions[index];
              return _QuickActionCard(item: item);
            },
          ),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({required this.item});

  final DashboardQuickActionItem item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceLightCard,
      borderRadius: AppDimensions.borderRadiusInput,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: AppDimensions.borderRadiusInput,
        child: Container(
          width: 118,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.spaceMD,
            vertical: AppDimensions.spaceSM,
          ),
          decoration: BoxDecoration(
            borderRadius: AppDimensions.borderRadiusInput,
            border: Border.all(color: AppColors.borderLightSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: item.bgColor,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(item.icon, size: 17, color: item.color),
              ),
              const SizedBox(height: 6),
              Text(
                item.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Vue générale : statistiques Membres & Activités issues du backend.
class DashboardGeneralOverviewSection extends StatelessWidget {
  const DashboardGeneralOverviewSection({
    super.key,
    this.members,
    this.events,
    this.onTapMembers,
    this.onTapEvents,
  });

  final DashboardMembersSummary? members;
  final DashboardEventsSummary? events;
  final VoidCallback? onTapMembers;
  final VoidCallback? onTapEvents;

  @override
  Widget build(BuildContext context) {
    if (members == null && events == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(title: 'Vue générale'),
        const SizedBox(height: AppDimensions.spaceSM),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (members != null)
              Expanded(
                child: _OverviewCard(
                  icon: Icons.people_alt_outlined,
                  iconColor: AppColors.info,
                  iconBg: AppColors.infoBgSubtle,
                  title: 'Fidèles',
                  primaryValue: '${members!.total}',
                  subtitle:
                      '${members!.active} actifs • +${members!.newInPeriod} nouveaux',
                  onTap: onTapMembers,
                ),
              ),
            if (members != null && events != null)
              const SizedBox(width: AppDimensions.spaceMD),
            if (events != null)
              Expanded(
                child: _OverviewCard(
                  icon: Icons.event_available_outlined,
                  iconColor: AppColors.warning,
                  iconBg: AppColors.warningBgSubtle,
                  title: 'Activités',
                  primaryValue: '${events!.upcoming}',
                  subtitle:
                      'À venir • ${events!.inPeriod} sur la période',
                  onTap: onTapEvents,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.primaryValue,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String primaryValue;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.surfaceLightCard,
      borderRadius: AppDimensions.borderRadiusCard,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppDimensions.borderRadiusCard,
        child: Container(
          padding: const EdgeInsets.all(AppDimensions.spaceLG),
          decoration: BoxDecoration(
            borderRadius: AppDimensions.borderRadiusCard,
            boxShadow: AppDimensions.lightCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 18, color: iconColor),
                  ),
                  const SizedBox(width: AppDimensions.spaceSM),
                  Expanded(
                    child: Text(
                      title,
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.spaceMD),
              Text(
                primaryValue,
                style: textTheme.displayLarge?.copyWith(
                  fontSize: 24,
                  color: AppColors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Synthèse financière détaillée pour la devise active (USD ou CDF).
class DashboardFinancesSection extends StatelessWidget {
  const DashboardFinancesSection({
    super.key,
    required this.currencySummary,
    this.onTapContributions,
    this.onTapExpenses,
  });

  final DashboardCurrencySummary currencySummary;
  final VoidCallback? onTapContributions;
  final VoidCallback? onTapExpenses;

  @override
  Widget build(BuildContext context) {
    final code = currencySummary.currency.code;
    final contributions = currencySummary.contributions;
    final expenses = currencySummary.expenses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Synthèse financière ($code)',
        ),
        const SizedBox(height: AppDimensions.spaceSM),
        Row(
          children: [
            if (contributions != null)
              Expanded(
                child: _FinanceMetricCard(
                  title: 'Contributions',
                  amount: DashboardAmountFormatter.format(
                    contributions.total,
                    currencyCode: code,
                  ),
                  countLabel:
                      '${contributions.count} opération${contributions.count != 1 ? 's' : ''}',
                  changeLabel: currencySummary.changeContributions != null
                      ? DashboardAmountFormatter.formatSignedChange(
                          currencySummary.changeContributions!,
                          currencyCode: code,
                        )
                      : null,
                  accentColor: AppColors.success,
                  bgColor: AppColors.successBgSubtle,
                  icon: Icons.south_west_rounded,
                  onTap: onTapContributions,
                ),
              ),
            if (contributions != null && expenses != null)
              const SizedBox(width: AppDimensions.spaceMD),
            if (expenses != null)
              Expanded(
                child: _FinanceMetricCard(
                  title: 'Dépenses',
                  amount: DashboardAmountFormatter.format(
                    expenses.total,
                    currencyCode: code,
                  ),
                  countLabel:
                      '${expenses.count} opération${expenses.count != 1 ? 's' : ''}',
                  changeLabel: currencySummary.changeExpenses != null
                      ? DashboardAmountFormatter.formatSignedChange(
                          currencySummary.changeExpenses!,
                          currencyCode: code,
                        )
                      : null,
                  accentColor: AppColors.error,
                  bgColor: AppColors.errorBgSubtle,
                  icon: Icons.north_east_rounded,
                  onTap: onTapExpenses,
                ),
              ),
          ],
        ),
        if (currencySummary.balance != null) ...[
          const SizedBox(height: AppDimensions.spaceMD),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.spaceLG,
              vertical: AppDimensions.spaceMD,
            ),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: AppDimensions.borderRadiusInput,
            ),
            child: Row(
              children: [
                Text(
                  'Solde net ($code)',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textOnDarkSecondary,
                      ),
                ),
                const Spacer(),
                Text(
                  DashboardAmountFormatter.format(
                    currencySummary.balance!,
                    currencyCode: code,
                  ),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.textOnDarkPrimary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ),
        ],
        if (contributions != null && contributions.byCategory.isNotEmpty) ...[
          const SizedBox(height: AppDimensions.spaceMD),
          _CategoryBreakdownCard(
            title: 'Contributions par catégorie ($code)',
            categories: contributions.byCategory,
            currencyCode: code,
            barColor: AppColors.success,
          ),
        ],
        if (expenses != null && expenses.byCategory.isNotEmpty) ...[
          const SizedBox(height: AppDimensions.spaceMD),
          _CategoryBreakdownCard(
            title: 'Dépenses par catégorie ($code)',
            categories: expenses.byCategory,
            currencyCode: code,
            barColor: AppColors.error,
          ),
        ],
      ],
    );
  }
}

class _FinanceMetricCard extends StatelessWidget {
  const _FinanceMetricCard({
    required this.title,
    required this.amount,
    required this.countLabel,
    this.changeLabel,
    required this.accentColor,
    required this.bgColor,
    required this.icon,
    this.onTap,
  });

  final String title;
  final String amount;
  final String countLabel;
  final String? changeLabel;
  final Color accentColor;
  final Color bgColor;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.surfaceLightCard,
      borderRadius: AppDimensions.borderRadiusCard,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppDimensions.borderRadiusCard,
        child: Container(
          padding: const EdgeInsets.all(AppDimensions.spaceLG),
          decoration: BoxDecoration(
            borderRadius: AppDimensions.borderRadiusCard,
            boxShadow: AppDimensions.lightCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: bgColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 15, color: accentColor),
                  ),
                  const SizedBox(width: AppDimensions.spaceSM),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.spaceSM),
              Text(
                amount,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                countLabel,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (changeLabel != null) ...[
                const SizedBox(height: 4),
                Text(
                  'vs préc. : $changeLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  const _CategoryBreakdownCard({
    required this.title,
    required this.categories,
    required this.currencyCode,
    required this.barColor,
  });

  final String title;
  final List<DashboardCategoryBreakdown> categories;
  final String currencyCode;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    var maxTotal = 0.0;
    for (final cat in categories) {
      final val = double.tryParse(cat.total) ?? 0.0;
      if (val > maxTotal) maxTotal = val;
    }

    return Container(
      padding: const EdgeInsets.all(AppDimensions.spaceLG),
      decoration: BoxDecoration(
        color: AppColors.surfaceLightCard,
        borderRadius: AppDimensions.borderRadiusCard,
        boxShadow: AppDimensions.lightCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          for (var i = 0; i < categories.length; i++) ...[
            if (i > 0) const SizedBox(height: AppDimensions.spaceSM),
            _CategoryRow(
              category: categories[i],
              currencyCode: currencyCode,
              ratio: maxTotal > 0
                  ? ((double.tryParse(categories[i].total) ?? 0.0) / maxTotal)
                      .clamp(0.05, 1.0)
                  : 0.0,
              barColor: barColor,
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.currencyCode,
    required this.ratio,
    required this.barColor,
  });

  final DashboardCategoryBreakdown category;
  final String currencyCode;
  final double ratio;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${category.name} (${category.count})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.spaceSM),
            Text(
              DashboardAmountFormatter.format(
                category.total,
                currencyCode: currencyCode,
              ),
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: AppDimensions.borderRadiusPill,
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: AppColors.dividerLight,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }
}

/// Section Activités à venir (`GET /dashboard/upcoming-events`).
class DashboardUpcomingEventsSection extends StatelessWidget {
  const DashboardUpcomingEventsSection({
    super.key,
    this.eventsModel,
    this.error,
    required this.onTapAll,
    required this.onTapEvent,
    required this.onRetry,
  });

  final DashboardUpcomingEventsModel? eventsModel;
  final String? error;
  final VoidCallback onTapAll;
  final ValueChanged<EventModel> onTapEvent;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Activités à venir',
          actionLabel: 'Voir tout',
          onAction: onTapAll,
        ),
        const SizedBox(height: AppDimensions.spaceSM),
        if (error != null)
          _SectionErrorCard(message: error!, onRetry: onRetry)
        else if (eventsModel == null || eventsModel!.events.isEmpty)
          const _SectionEmptyCard(
            icon: Icons.event_busy_outlined,
            message: 'Aucune activité à venir pour le moment.',
          )
        else
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceLightCard,
              borderRadius: AppDimensions.borderRadiusCard,
              boxShadow: AppDimensions.lightCardShadow,
            ),
            child: Column(
              children: [
                for (var i = 0; i < eventsModel!.events.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.dividerLight,
                    ),
                  _UpcomingEventTile(
                    event: eventsModel!.events[i],
                    onTap: () => onTapEvent(eventsModel!.events[i]),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _UpcomingEventTile extends StatelessWidget {
  const _UpcomingEventTile({
    required this.event,
    required this.onTap,
  });

  final EventModel event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dt = event.startsAtDateTime?.toLocal();
    final dateStr = dt != null
        ? '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} • ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}'
        : event.startsAt;

    return InkWell(
      onTap: onTap,
      borderRadius: AppDimensions.borderRadiusCard,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceLG,
          vertical: AppDimensions.spaceMD,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: AppColors.warningBgSubtle,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.event_rounded,
                size: 18,
                color: AppColors.warning,
              ),
            ),
            const SizedBox(width: AppDimensions.spaceMD),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    event.location != null && event.location!.isNotEmpty
                        ? '$dateStr • ${event.location}'
                        : dateStr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppDimensions.spaceSM),
            _StatusBadge(
              label: EventStatus.labelOf(event.status),
              color: event.isInProgress ? AppColors.info : AppColors.warning,
              bgColor: event.isInProgress
                  ? AppColors.infoBgSubtle
                  : AppColors.warningBgSubtle,
            ),
          ],
        ),
      ),
    );
  }
}

/// Section Opérations récentes (`GET /dashboard/recent-activities`).
class DashboardRecentActivitiesSection extends StatelessWidget {
  const DashboardRecentActivitiesSection({
    super.key,
    this.activities,
    this.error,
    required this.onTapContribution,
    required this.onTapExpense,
    required this.onRetry,
  });

  final DashboardRecentActivitiesModel? activities;
  final String? error;
  final ValueChanged<ContributionModel> onTapContribution;
  final ValueChanged<ExpenseModel> onTapExpense;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(title: 'Opérations récentes'),
        const SizedBox(height: AppDimensions.spaceSM),
        if (error != null)
          _SectionErrorCard(message: error!, onRetry: onRetry)
        else if (activities == null || activities!.isEmpty)
          const _SectionEmptyCard(
            icon: Icons.receipt_long_outlined,
            message: 'Aucune opération financière récente.',
          )
        else
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceLightCard,
              borderRadius: AppDimensions.borderRadiusCard,
              boxShadow: AppDimensions.lightCardShadow,
            ),
            child: Column(
              children: [
                ..._buildRows(activities!),
              ],
            ),
          ),
      ],
    );
  }

  List<Widget> _buildRows(DashboardRecentActivitiesModel data) {
    final items = <_ActivityRowItem>[];

    for (final c in data.contributions) {
      items.add(
        _ActivityRowItem(
          sortDate: c.contributedAtDateTime ?? DateTime(1970),
          title: c.memberDisplayName,
          subtitle:
              '${c.category?.name ?? 'Contribution'} • ${ContributionPaymentMethod.labelOf(c.paymentMethod)}',
          amountText: DashboardAmountFormatter.format(
            c.amount,
            currencyCode: c.currency?.code ?? 'USD',
          ),
          dateText: _shortDate(c.contributedAtDateTime),
          isIncome: true,
          isCancelled: c.isCancelled,
          onTap: () => onTapContribution(c),
        ),
      );
    }

    for (final e in data.expenses) {
      items.add(
        _ActivityRowItem(
          sortDate: e.spentAtDateTime ?? DateTime(1970),
          title: e.label,
          subtitle:
              '${e.category?.name ?? 'Dépense'} • ${ExpensePaymentMethod.labelOf(e.paymentMethod)}',
          amountText: DashboardAmountFormatter.format(
            e.amount,
            currencyCode: e.currency?.code ?? 'USD',
          ),
          dateText: _shortDate(e.spentAtDateTime),
          isIncome: false,
          isCancelled: e.isCancelled,
          onTap: () => onTapExpense(e),
        ),
      );
    }

    items.sort((a, b) => b.sortDate.compareTo(a.sortDate));
    final visible = items.take(6).toList(growable: false);

    final widgets = <Widget>[];
    for (var i = 0; i < visible.length; i++) {
      if (i > 0) {
        widgets.add(
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColors.dividerLight,
          ),
        );
      }
      widgets.add(_ActivityTile(item: visible[i]));
    }
    return widgets;
  }

  static String _shortDate(DateTime? dt) {
    if (dt == null) return '';
    final local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}';
  }
}

class _ActivityRowItem {
  const _ActivityRowItem({
    required this.sortDate,
    required this.title,
    required this.subtitle,
    required this.amountText,
    required this.dateText,
    required this.isIncome,
    required this.isCancelled,
    required this.onTap,
  });

  final DateTime sortDate;
  final String title;
  final String subtitle;
  final String amountText;
  final String dateText;
  final bool isIncome;
  final bool isCancelled;
  final VoidCallback onTap;
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.item});

  final _ActivityRowItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = item.isCancelled
        ? AppColors.textMuted
        : (item.isIncome ? AppColors.success : AppColors.error);
    final bg = item.isCancelled
        ? AppColors.dividerLight.withValues(alpha: 0.4)
        : (item.isIncome ? AppColors.successBgSubtle : AppColors.errorBgSubtle);

    return InkWell(
      onTap: item.onTap,
      borderRadius: AppDimensions.borderRadiusCard,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceLG,
          vertical: AppDimensions.spaceMD,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(
                item.isIncome
                    ? Icons.south_west_rounded
                    : Icons.north_east_rounded,
                size: 18,
                color: accent,
              ),
            ),
            const SizedBox(width: AppDimensions.spaceMD),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.textPrimary,
                      decoration: item.isCancelled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppDimensions.spaceSM),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.amountText,
                  style: textTheme.titleMedium?.copyWith(
                    color: item.isCancelled ? AppColors.textMuted : accent,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    decoration: item.isCancelled
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.isCancelled ? 'Annulée' : item.dateText,
                  style: textTheme.bodySmall?.copyWith(
                    color: item.isCancelled
                        ? AppColors.error
                        : AppColors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: textTheme.titleLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              actionLabel!,
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.info,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.color,
    required this.bgColor,
  });

  final String label;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppDimensions.borderRadiusPill,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _SectionEmptyCard extends StatelessWidget {
  const _SectionEmptyCard({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spaceXL),
      decoration: BoxDecoration(
        color: AppColors.surfaceLightCard,
        borderRadius: AppDimensions.borderRadiusCard,
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.textMuted),
          const SizedBox(width: AppDimensions.spaceMD),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionErrorCard extends StatelessWidget {
  const _SectionErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spaceLG),
      decoration: BoxDecoration(
        color: AppColors.errorBgSubtle,
        borderRadius: AppDimensions.borderRadiusCard,
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error),
          const SizedBox(width: AppDimensions.spaceMD),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}

/// État d'erreur global du Dashboard avec bouton Réessayer.
class DashboardErrorView extends StatelessWidget {
  const DashboardErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.space2XL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: AppColors.error,
            ),
            const SizedBox(height: AppDimensions.spaceMD),
            Text(
              'Chargement impossible',
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceXL),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}

/// État de chargement sobre sur la feuille claire.
class DashboardLoadingView extends StatelessWidget {
  const DashboardLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppDimensions.spaceXL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SkeletonBox(width: 140, height: 18),
          const SizedBox(height: AppDimensions.spaceMD),
          Row(
            children: const [
              Expanded(child: _SkeletonBox(height: 104)),
              SizedBox(width: AppDimensions.spaceMD),
              Expanded(child: _SkeletonBox(height: 104)),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceXL),
          const _SkeletonBox(width: 180, height: 18),
          const SizedBox(height: AppDimensions.spaceMD),
          const _SkeletonBox(height: 120),
          const SizedBox(height: AppDimensions.spaceXL),
          const _SkeletonBox(height: 140),
        ],
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({this.width = double.infinity, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceLightCard.withValues(alpha: 0.72),
        borderRadius: AppDimensions.borderRadiusCard,
      ),
    );
  }
}

