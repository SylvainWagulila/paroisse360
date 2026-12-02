import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/models/dashboard_model.dart';

/// En-tête du Dashboard : avatar utilisateur, accueil personnalisé, rôle et
/// bouton de déconnexion.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.userName,
    required this.userInitials,
    this.roleLabel,
    required this.isLoggingOut,
    required this.onLogout,
    this.userNameKey,
    this.logoutButtonKey,
  });

  final String userName;
  final String userInitials;
  final String? roleLabel;
  final bool isLoggingOut;
  final VoidCallback onLogout;
  final Key? userNameKey;
  final Key? logoutButtonKey;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.surfaceGlassElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.72),
              width: 1.5,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            userInitials,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.textOnDarkPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.spaceMD),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                roleLabel ?? 'Tableau de bord',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.textOnDarkSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                userName,
                key: userNameKey,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.textOnDarkPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppDimensions.spaceSM),
        IconButton(
          key: logoutButtonKey,
          tooltip: 'Se déconnecter',
          onPressed: isLoggingOut ? null : onLogout,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surfaceGlass,
            side: const BorderSide(color: AppColors.borderGlass),
            minimumSize: const Size(42, 42),
          ),
          icon: isLoggingOut
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.textOnDarkPrimary,
                  ),
                )
              : const Icon(
                  Icons.logout_rounded,
                  color: AppColors.textOnDarkPrimary,
                  size: 19,
                ),
        ),
      ],
    );
  }
}

/// Barre de filtres de période et sélecteur de devise `[USD | CDF]`.
class DashboardFilterBar extends StatelessWidget {
  const DashboardFilterBar({
    super.key,
    required this.selectedPeriodKey,
    required this.onSelectPeriod,
    this.customRangeLabel,
    required this.currencyCodes,
    this.selectedCurrencyCode,
    required this.onSelectCurrency,
  });

  final String selectedPeriodKey;
  final ValueChanged<String> onSelectPeriod;
  final String? customRangeLabel;
  final List<String> currencyCodes;
  final String? selectedCurrencyCode;
  final ValueChanged<String> onSelectCurrency;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: DashboardPeriodKey.all.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppDimensions.spaceSM),
                  itemBuilder: (context, index) {
                    final key = DashboardPeriodKey.all[index];
                    final isSelected = key == selectedPeriodKey;
                    final label = key == DashboardPeriodKey.custom &&
                            isSelected &&
                            customRangeLabel != null
                        ? customRangeLabel!
                        : DashboardPeriodKey.labelOf(key);

                    return _PeriodChip(
                      label: label,
                      selected: isSelected,
                      onTap: () => onSelectPeriod(key),
                    );
                  },
                ),
              ),
            ),
            if (currencyCodes.length > 1) ...[
              const SizedBox(width: AppDimensions.spaceSM),
              _CurrencyToggle(
                codes: currencyCodes,
                selectedCode: selectedCurrencyCode ?? currencyCodes.first,
                onChanged: onSelectCurrency,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppDimensions.borderRadiusPill,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? Colors.white : AppColors.surfaceGlass,
          borderRadius: AppDimensions.borderRadiusPill,
          border: Border.all(
            color: selected ? Colors.white : AppColors.borderGlass,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected
                    ? AppColors.textPrimary
                    : AppColors.textOnDarkSecondary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
        ),
      ),
    );
  }
}

class _CurrencyToggle extends StatelessWidget {
  const _CurrencyToggle({
    required this.codes,
    required this.selectedCode,
    required this.onChanged,
  });

  final List<String> codes;
  final String selectedCode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceGlass,
        borderRadius: AppDimensions.borderRadiusPill,
        border: Border.all(color: AppColors.borderGlass),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final code in codes)
            GestureDetector(
              onTap: () => onChanged(code),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: code == selectedCode
                      ? Colors.white
                      : Colors.transparent,
                  borderRadius: AppDimensions.borderRadiusPill,
                ),
                child: Text(
                  code,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: code == selectedCode
                            ? AppColors.textPrimary
                            : AppColors.textOnDarkSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Carte cockpit sombre affichant le chiffre financier clé de la devise active
/// et le graphique d'évolution `fl_chart`.
class DashboardFinancialCockpit extends StatelessWidget {
  const DashboardFinancialCockpit({
    super.key,
    required this.currencySummary,
    this.currencyChart,
    this.chartsError,
    this.onRetryCharts,
  });

  final DashboardCurrencySummary currencySummary;
  final DashboardCurrencyChart? currencyChart;
  final String? chartsError;
  final VoidCallback? onRetryCharts;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final code = currencySummary.currency.code;

    final String heroLabel;
    final String heroAmount;
    final String? heroChange;

    if (currencySummary.balance != null) {
      heroLabel = 'Solde net ($code)';
      heroAmount = DashboardAmountFormatter.format(
        currencySummary.balance!,
        currencyCode: code,
      );
      heroChange = currencySummary.changeBalance;
    } else if (currencySummary.contributions != null) {
      heroLabel = 'Contributions ($code)';
      heroAmount = DashboardAmountFormatter.format(
        currencySummary.contributions!.total,
        currencyCode: code,
      );
      heroChange = currencySummary.changeContributions;
    } else {
      heroLabel = 'Dépenses ($code)';
      heroAmount = DashboardAmountFormatter.format(
        currencySummary.expenses?.total ?? '0.00',
        currencyCode: code,
      );
      heroChange = currencySummary.changeExpenses;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.spaceLG),
      decoration: AppDimensions.glassCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  heroLabel,
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.textOnDarkSecondary,
                  ),
                ),
              ),
              if (heroChange != null)
                _DeltaPill(
                  changeRaw: heroChange,
                  currencyCode: code,
                ),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceXS),
          Text(
            heroAmount,
            style: textTheme.displayLarge?.copyWith(
              color: AppColors.textOnDarkPrimary,
              fontSize: 26,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppDimensions.spaceMD),
          if (chartsError != null)
            _ChartErrorBanner(message: chartsError!, onRetry: onRetryCharts)
          else if (currencyChart != null)
            _ParoisseSplineChart(chart: currencyChart!),
        ],
      ),
    );
  }
}

class _DeltaPill extends StatelessWidget {
  const _DeltaPill({
    required this.changeRaw,
    required this.currencyCode,
  });

  final String changeRaw;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final isNegative = changeRaw.trim().startsWith('-');
    final isZero = changeRaw.trim() == '0' || changeRaw.trim() == '0.00';
    final color = isZero
        ? AppColors.textOnDarkSecondary
        : (isNegative ? AppColors.errorOnDark : AppColors.successOnDark);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: AppDimensions.borderRadiusPill,
      ),
      child: Text(
        DashboardAmountFormatter.formatSignedChange(
          changeRaw,
          currencyCode: currencyCode,
        ),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
      ),
    );
  }
}

class _ChartErrorBanner extends StatelessWidget {
  const _ChartErrorBanner({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.spaceMD,
        vertical: AppDimensions.spaceSM,
      ),
      decoration: BoxDecoration(
        color: AppColors.errorOnDark.withValues(alpha: 0.14),
        borderRadius: AppDimensions.borderRadiusInput,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.errorOnDark,
          ),
          const SizedBox(width: AppDimensions.spaceSM),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textOnDarkPrimary,
                  ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: const Text(
                'Réessayer',
                style: TextStyle(color: AppColors.accent),
              ),
            ),
        ],
      ),
    );
  }
}

class _ParoisseSplineChart extends StatelessWidget {
  const _ParoisseSplineChart({required this.chart});

  final DashboardCurrencyChart chart;

  @override
  Widget build(BuildContext context) {
    if (!chart.hasData) {
      return Container(
        height: 92,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.primaryDark.withValues(alpha: 0.28),
          borderRadius: AppDimensions.borderRadiusInput,
        ),
        child: Text(
          'Aucune opération en ${chart.currency.code} sur cette période',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textOnDarkSecondary,
              ),
        ),
      );
    }

    final contribPoints = chart.contributions;
    final expensePoints = chart.expenses;
    final basePoints =
        contribPoints.isNotEmpty ? contribPoints : expensePoints;

    if (basePoints.isEmpty) {
      return const SizedBox.shrink();
    }

    final contribSpots = [
      for (var i = 0; i < contribPoints.length; i++)
        FlSpot(i.toDouble(), contribPoints[i].plotValue),
    ];
    final expenseSpots = [
      for (var i = 0; i < expensePoints.length; i++)
        FlSpot(i.toDouble(), expensePoints[i].plotValue),
    ];

    var maxY = 0.0;
    for (final s in contribSpots) {
      if (s.y > maxY) maxY = s.y;
    }
    for (final s in expenseSpots) {
      if (s.y > maxY) maxY = s.y;
    }
    final topY = maxY <= 0 ? 10.0 : maxY * 1.18;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 124,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: topY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: topY / 3,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: Colors.white.withValues(alpha: 0.08),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    interval: _xLabelInterval(basePoints.length),
                    getTitlesWidget: (value, meta) {
                      final idx = value.round();
                      if (idx < 0 || idx >= basePoints.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _shortPeriodLabel(basePoints[idx].period),
                          style: const TextStyle(
                            color: AppColors.textOnDarkSecondary,
                            fontSize: 10,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => AppColors.surfaceGlassElevated,
                  tooltipBorderRadius: AppDimensions.borderRadiusTooltip,
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      final isExpense =
                          contribSpots.isNotEmpty && spot.barIndex == 1 ||
                              (contribSpots.isEmpty && spot.barIndex == 0);
                      final list = isExpense ? expensePoints : contribPoints;
                      final idx = spot.spotIndex;
                      final point = idx >= 0 && idx < list.length
                          ? list[idx]
                          : null;
                      final prefix = isExpense ? 'Dép.' : 'Contrib.';
                      final amountText = point != null
                          ? DashboardAmountFormatter.format(
                              point.amount,
                              currencyCode: chart.currency.code,
                            )
                          : spot.y.toStringAsFixed(2);
                      return LineTooltipItem(
                        '$prefix $amountText\n${point?.period ?? ''}',
                        const TextStyle(
                          color: AppColors.textOnDarkPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    }).toList();
                  },
                ),
              ),
              lineBarsData: [
                if (contribSpots.isNotEmpty)
                  LineChartBarData(
                    spots: contribSpots,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    color: AppColors.textOnDarkPrimary,
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.20),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                if (expenseSpots.isNotEmpty)
                  LineChartBarData(
                    spots: expenseSpots,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    color: AppColors.accent,
                    barWidth: 2.0,
                    dashArray: const [5, 4],
                    dotData: const FlDotData(show: false),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppDimensions.spaceSM),
        Row(
          children: [
            if (contribSpots.isNotEmpty)
              const _LegendDot(
                color: AppColors.textOnDarkPrimary,
                label: 'Contributions',
              ),
            if (contribSpots.isNotEmpty && expenseSpots.isNotEmpty)
              const SizedBox(width: AppDimensions.spaceLG),
            if (expenseSpots.isNotEmpty)
              const _LegendDot(
                color: AppColors.accent,
                label: 'Dépenses',
              ),
          ],
        ),
      ],
    );
  }

  double _xLabelInterval(int count) {
    if (count <= 6) return 1;
    if (count <= 14) return 3;
    return (count / 5).ceilToDouble();
  }

  String _shortPeriodLabel(String raw) {
    if (raw.length == 10) {
      // Y-m-d -> d/m
      return '${raw.substring(8, 10)}/${raw.substring(5, 7)}';
    }
    if (raw.length == 7) {
      // Y-m -> m/yy
      return '${raw.substring(5, 7)}/${raw.substring(2, 4)}';
    }
    return raw;
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textOnDarkSecondary,
              ),
        ),
      ],
    );
  }
}

