<?php

namespace App\Services;

use App\Models\Contribution;
use App\Models\Currency;
use App\Models\Event;
use App\Models\Expense;
use App\Models\Member;
use App\Models\User;
use App\Support\DashboardPeriod;
use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Collection;

/**
 * Agrégations en lecture seule du tableau de bord.
 *
 * Le service ne modifie aucune donnée financière et ne convertit jamais une
 * devise. Les transactions annulées sont exclues des totaux actifs et les
 * montants sont additionnés avec une arithmétique décimale exacte.
 */
final class DashboardService
{
    /**
     * @return array<string, mixed>
     */
    public function summary(User $user, DashboardPeriod $period, ?string $currencyCode = null): array
    {
        $access = $this->access($user);
        $data = [
            'period' => $period->toArray(),
            'access' => $access,
        ];

        if ($access['members']) {
            $data['members'] = $this->memberIndicators($period);
        }

        if ($access['events']) {
            $data['events'] = $this->eventIndicators($period);
        }

        if ($access['contributions'] || $access['expenses']) {
            $data['finances'] = $this->financialIndicators($period, $currencyCode, $access);
        }

        return $data;
    }

    /**
     * @return array<string, mixed>
     */
    public function charts(
        User $user,
        DashboardPeriod $period,
        ?string $currencyCode,
        string $groupBy = 'month',
    ): array {
        $access = $this->access($user);
        $currencies = $this->resolveCurrencies($period, $currencyCode, $access);
        $currencyIds = $this->currencyIds($currencies);

        $contributionRows = $access['contributions'] && $currencyIds !== []
            ? $this->contributionDailyTotals($period, $currencyIds)
            : collect();

        $expenseRows = $access['expenses'] && $currencyIds !== []
            ? $this->expenseDailyTotals($period, $currencyIds)
            : collect();

        $bucketKeys = $period->bucketKeys($groupBy);
        $series = [];
        $hasData = false;

        foreach ($currencies as $currency) {
            $entry = [
                'currency' => $this->currencyPayload($currency),
                'has_data' => false,
            ];

            if ($access['contributions']) {
                $points = $this->buildChartPoints($bucketKeys, $contributionRows, (int) $currency->id, $groupBy);
                $entry['contributions'] = $points;
                $entry['has_data'] = $entry['has_data'] || $this->pointsHaveData($points);
            }

            if ($access['expenses']) {
                $points = $this->buildChartPoints($bucketKeys, $expenseRows, (int) $currency->id, $groupBy);
                $entry['expenses'] = $points;
                $entry['has_data'] = $entry['has_data'] || $this->pointsHaveData($points);
            }

            $hasData = $hasData || $entry['has_data'];
            $series[] = $entry;
        }

        return [
            'period' => $period->toArray(),
            'group_by' => $groupBy,
            'access' => $access,
            'currencies' => $series,
            'has_data' => $hasData,
        ];
    }

    /**
     * @return Collection<int, Contribution>
     */
    public function recentContributions(int $limit): Collection
    {
        return Contribution::query()
            ->with(ContributionService::eagerRelations())
            ->orderByDesc('contributed_at')
            ->orderByDesc('id')
            ->limit($limit)
            ->get();
    }

    /**
     * @return Collection<int, Expense>
     */
    public function recentExpenses(int $limit): Collection
    {
        return Expense::query()
            ->with(ExpenseService::eagerRelations())
            ->orderByDesc('spent_at')
            ->orderByDesc('id')
            ->limit($limit)
            ->get();
    }

    /**
     * @return Collection<int, Event>
     */
    public function upcomingEvents(int $limit): Collection
    {
        return Event::query()
            ->with(['manager:id,name', 'targetCurrency:id,code,name,symbol'])
            ->whereIn('status', Event::NON_CANCELLED_STATUSES)
            ->where('starts_at', '>=', CarbonImmutable::now('UTC'))
            ->orderBy('starts_at')
            ->orderBy('id')
            ->limit($limit)
            ->get();
    }

    /**
     * @return array{members: bool, events: bool, contributions: bool, expenses: bool}
     */
    public function access(User $user): array
    {
        return [
            'members' => $user->can('members.view'),
            'events' => $user->can('events.view'),
            'contributions' => $user->can('contributions.view'),
            'expenses' => $user->can('expenses.view'),
        ];
    }

    /**
     * @return array{total: int, active: int, archived: int, new_in_period: int}
     */
    private function memberIndicators(DashboardPeriod $period): array
    {
        $row = Member::query()->selectRaw(
            'COUNT(*) as total,
             COALESCE(SUM(CASE WHEN status = ? THEN 1 ELSE 0 END), 0) as active,
             COALESCE(SUM(CASE WHEN status = ? THEN 1 ELSE 0 END), 0) as archived,
             COALESCE(SUM(CASE WHEN registration_date BETWEEN ? AND ? THEN 1 ELSE 0 END), 0) as new_in_period',
            [
                Member::STATUS_ACTIVE,
                Member::STATUS_ARCHIVED,
                $period->start->toDateString(),
                $period->end->toDateString(),
            ],
        )->first();

        return [
            'total' => (int) ($row->total ?? 0),
            'active' => (int) ($row->active ?? 0),
            'archived' => (int) ($row->archived ?? 0),
            'new_in_period' => (int) ($row->new_in_period ?? 0),
        ];
    }

    /**
     * @return array{upcoming: int, in_period: int, by_status: array<string, int>}
     */
    private function eventIndicators(DashboardPeriod $period): array
    {
        $row = Event::query()->selectRaw(
            'COUNT(*) as total_in_period,
             COALESCE(SUM(CASE WHEN status = ? THEN 1 ELSE 0 END), 0) as planned,
             COALESCE(SUM(CASE WHEN status = ? THEN 1 ELSE 0 END), 0) as in_progress,
             COALESCE(SUM(CASE WHEN status = ? THEN 1 ELSE 0 END), 0) as finished,
             COALESCE(SUM(CASE WHEN status = ? THEN 1 ELSE 0 END), 0) as cancelled',
            [
                Event::STATUS_PLANNED,
                Event::STATUS_IN_PROGRESS,
                Event::STATUS_FINISHED,
                Event::STATUS_CANCELLED,
            ],
        )
            ->whereBetween('starts_at', [$period->start, $period->end])
            ->first();

        $upcoming = Event::query()
            ->whereIn('status', Event::NON_CANCELLED_STATUSES)
            ->where('starts_at', '>=', CarbonImmutable::now('UTC'))
            ->count();

        return [
            'upcoming' => $upcoming,
            'in_period' => (int) ($row->total_in_period ?? 0),
            'by_status' => [
                Event::STATUS_PLANNED => (int) ($row->planned ?? 0),
                Event::STATUS_IN_PROGRESS => (int) ($row->in_progress ?? 0),
                Event::STATUS_FINISHED => (int) ($row->finished ?? 0),
                Event::STATUS_CANCELLED => (int) ($row->cancelled ?? 0),
            ],
        ];
    }

    /**
     * @param  array{members: bool, events: bool, contributions: bool, expenses: bool}  $access
     * @return array<string, mixed>
     */
    private function financialIndicators(
        DashboardPeriod $period,
        ?string $currencyCode,
        array $access,
    ): array {
        $currencies = $this->resolveCurrencies($period, $currencyCode, $access);
        $currencyIds = $this->currencyIds($currencies);

        $contributionRows = $access['contributions'] && $currencyIds !== []
            ? $this->contributionCategoryTotals($period, $currencyIds)
            : collect();

        $expenseRows = $access['expenses'] && $currencyIds !== []
            ? $this->expenseCategoryTotals($period, $currencyIds)
            : collect();

        $previousContributions = $access['contributions'] && $currencyIds !== []
            ? $this->contributionTotals($period->previousStart, $period->previousEnd, $currencyIds)
            : collect();

        $previousExpenses = $access['expenses'] && $currencyIds !== []
            ? $this->expenseTotals($period->previousStart, $period->previousEnd, $currencyIds)
            : collect();

        $entries = [];

        foreach ($currencies as $currency) {
            $entry = [
                'currency' => $this->currencyPayload($currency),
                'has_data' => false,
                'previous' => [],
                'change' => [],
            ];

            $contributionTotal = '0.00';
            $contributionCount = 0;
            $expenseTotal = '0.00';
            $expenseCount = 0;

            if ($access['contributions']) {
                [$contributionTotal, $contributionCount, $categories] = $this->categoryBreakdown(
                    $contributionRows->filter(
                        fn (object $row): bool => (int) $row->currency_id === (int) $currency->id,
                    ),
                );

                $entry['contributions'] = [
                    'total' => $contributionTotal,
                    'count' => $contributionCount,
                    'by_category' => $categories,
                ];

                $previous = $previousContributions->get($currency->id);
                $previousTotal = $this->formatAmount($previous->aggregate_total ?? null);
                $entry['previous']['contributions'] = [
                    'total' => $previousTotal,
                    'count' => (int) ($previous->aggregate_count ?? 0),
                ];
                $entry['change']['contributions'] = $this->subtractAmounts($contributionTotal, $previousTotal);
            }

            if ($access['expenses']) {
                [$expenseTotal, $expenseCount, $categories] = $this->categoryBreakdown(
                    $expenseRows->filter(
                        fn (object $row): bool => (int) $row->currency_id === (int) $currency->id,
                    ),
                );

                $entry['expenses'] = [
                    'total' => $expenseTotal,
                    'count' => $expenseCount,
                    'by_category' => $categories,
                ];

                $previous = $previousExpenses->get($currency->id);
                $previousTotal = $this->formatAmount($previous->aggregate_total ?? null);
                $entry['previous']['expenses'] = [
                    'total' => $previousTotal,
                    'count' => (int) ($previous->aggregate_count ?? 0),
                ];
                $entry['change']['expenses'] = $this->subtractAmounts($expenseTotal, $previousTotal);
            }

            if ($access['contributions'] && $access['expenses']) {
                $balance = $this->subtractAmounts($contributionTotal, $expenseTotal);
                $previousContributionTotal = $entry['previous']['contributions']['total'];
                $previousExpenseTotal = $entry['previous']['expenses']['total'];
                $previousBalance = $this->subtractAmounts($previousContributionTotal, $previousExpenseTotal);

                $entry['balance'] = $balance;
                $entry['previous']['balance'] = $previousBalance;
                $entry['change']['balance'] = $this->subtractAmounts($balance, $previousBalance);
            }

            $entry['has_data'] = ($access['contributions'] && $contributionCount > 0)
                || ($access['expenses'] && $expenseCount > 0);

            $entries[] = $entry;
        }

        return [
            'comparison_period' => [
                'start' => $period->previousStart->toIso8601String(),
                'end' => $period->previousEnd->toIso8601String(),
            ],
            'currencies' => $entries,
        ];
    }

    /**
     * @param  array{members: bool, events: bool, contributions: bool, expenses: bool}  $access
     * @return Collection<int, Currency>
     */
    private function resolveCurrencies(
        DashboardPeriod $period,
        ?string $currencyCode,
        array $access,
    ): Collection {
        if ($currencyCode !== null && $currencyCode !== '') {
            return Currency::query()
                ->where('code', $currencyCode)
                ->orderBy('code')
                ->get();
        }

        $currencyIds = collect();

        if ($access['contributions']) {
            $currencyIds = $currencyIds->merge(
                Contribution::query()
                    ->where('status', Contribution::STATUS_ACTIVE)
                    ->whereBetween('contributed_at', [$period->start, $period->end])
                    ->distinct()
                    ->pluck('currency_id'),
            );
        }

        if ($access['expenses']) {
            $currencyIds = $currencyIds->merge(
                Expense::query()
                    ->where('status', Expense::STATUS_ACTIVE)
                    ->whereBetween('spent_at', [$period->start, $period->end])
                    ->distinct()
                    ->pluck('currency_id'),
            );
        }

        $currencyIds = $currencyIds
            ->map(fn (mixed $id): int => (int) $id)
            ->unique()
            ->values()
            ->all();

        return Currency::query()
            ->where(function (Builder $query) use ($currencyIds): void {
                $query->where('is_active', true);

                if ($currencyIds !== []) {
                    $query->orWhereIn('id', $currencyIds);
                }
            })
            ->orderBy('code')
            ->get();
    }

    /**
     * @param  Collection<int, Currency>  $currencies
     * @return list<int>
     */
    private function currencyIds(Collection $currencies): array
    {
        return $currencies
            ->map(fn (Currency $currency): int => (int) $currency->id)
            ->values()
            ->all();
    }

    /**
     * @param  list<int>  $currencyIds
     * @return Collection<int, object>
     */
    private function contributionCategoryTotals(DashboardPeriod $period, array $currencyIds): Collection
    {
        return Contribution::query()
            ->join('contribution_categories as category', 'category.id', '=', 'contributions.category_id')
            ->where('contributions.status', Contribution::STATUS_ACTIVE)
            ->whereBetween('contributions.contributed_at', [$period->start, $period->end])
            ->whereIn('contributions.currency_id', $currencyIds)
            ->groupBy(
                'contributions.currency_id',
                'category.id',
                'category.name',
                'category.slug',
                'category.sort_order',
            )
            ->orderBy('category.sort_order')
            ->orderBy('category.name')
            ->selectRaw(
                'contributions.currency_id as currency_id,
                 category.id as category_id,
                 category.name as category_name,
                 category.slug as category_slug,
                 COUNT(*) as aggregate_count,
                 COALESCE(SUM(contributions.amount), 0) as aggregate_total',
            )
            ->get();
    }

    /**
     * @param  list<int>  $currencyIds
     * @return Collection<int, object>
     */
    private function expenseCategoryTotals(DashboardPeriod $period, array $currencyIds): Collection
    {
        return Expense::query()
            ->join('expense_categories as category', 'category.id', '=', 'expenses.category_id')
            ->where('expenses.status', Expense::STATUS_ACTIVE)
            ->whereBetween('expenses.spent_at', [$period->start, $period->end])
            ->whereIn('expenses.currency_id', $currencyIds)
            ->groupBy(
                'expenses.currency_id',
                'category.id',
                'category.name',
                'category.slug',
                'category.sort_order',
            )
            ->orderBy('category.sort_order')
            ->orderBy('category.name')
            ->selectRaw(
                'expenses.currency_id as currency_id,
                 category.id as category_id,
                 category.name as category_name,
                 category.slug as category_slug,
                 COUNT(*) as aggregate_count,
                 COALESCE(SUM(expenses.amount), 0) as aggregate_total',
            )
            ->get();
    }

    /**
     * @param  list<int>  $currencyIds
     * @return Collection<int|string, object>
     */
    private function contributionTotals(
        CarbonImmutable $start,
        CarbonImmutable $end,
        array $currencyIds,
    ): Collection {
        return Contribution::query()
            ->selectRaw('currency_id, COUNT(*) as aggregate_count, COALESCE(SUM(amount), 0) as aggregate_total')
            ->where('status', Contribution::STATUS_ACTIVE)
            ->whereBetween('contributed_at', [$start, $end])
            ->whereIn('currency_id', $currencyIds)
            ->groupBy('currency_id')
            ->get()
            ->keyBy('currency_id');
    }

    /**
     * @param  list<int>  $currencyIds
     * @return Collection<int|string, object>
     */
    private function expenseTotals(
        CarbonImmutable $start,
        CarbonImmutable $end,
        array $currencyIds,
    ): Collection {
        return Expense::query()
            ->selectRaw('currency_id, COUNT(*) as aggregate_count, COALESCE(SUM(amount), 0) as aggregate_total')
            ->where('status', Expense::STATUS_ACTIVE)
            ->whereBetween('spent_at', [$start, $end])
            ->whereIn('currency_id', $currencyIds)
            ->groupBy('currency_id')
            ->get()
            ->keyBy('currency_id');
    }

    /**
     * @param  list<int>  $currencyIds
     * @return Collection<int, object>
     */
    private function contributionDailyTotals(DashboardPeriod $period, array $currencyIds): Collection
    {
        return Contribution::query()
            ->selectRaw(
                'currency_id,
                 DATE(contributed_at) as transaction_day,
                 COUNT(*) as aggregate_count,
                 COALESCE(SUM(amount), 0) as aggregate_total',
            )
            ->where('status', Contribution::STATUS_ACTIVE)
            ->whereBetween('contributed_at', [$period->start, $period->end])
            ->whereIn('currency_id', $currencyIds)
            ->groupByRaw('currency_id, DATE(contributed_at)')
            ->get();
    }

    /**
     * @param  list<int>  $currencyIds
     * @return Collection<int, object>
     */
    private function expenseDailyTotals(DashboardPeriod $period, array $currencyIds): Collection
    {
        return Expense::query()
            ->selectRaw(
                'currency_id,
                 DATE(spent_at) as transaction_day,
                 COUNT(*) as aggregate_count,
                 COALESCE(SUM(amount), 0) as aggregate_total',
            )
            ->where('status', Expense::STATUS_ACTIVE)
            ->whereBetween('spent_at', [$period->start, $period->end])
            ->whereIn('currency_id', $currencyIds)
            ->groupByRaw('currency_id, DATE(spent_at)')
            ->get();
    }

    /**
     * @param  Collection<int, object>  $rows
     * @return array{0: string, 1: int, 2: list<array<string, mixed>>}
     */
    private function categoryBreakdown(Collection $rows): array
    {
        $total = '0.00';
        $count = 0;
        $categories = [];

        foreach ($rows as $row) {
            $amount = $this->formatAmount($row->aggregate_total);
            $categoryCount = (int) $row->aggregate_count;

            $total = $this->addAmounts($total, $amount);
            $count += $categoryCount;

            $categories[] = [
                'category_id' => (int) $row->category_id,
                'name' => $row->category_name,
                'slug' => $row->category_slug,
                'total' => $amount,
                'count' => $categoryCount,
            ];
        }

        return [$total, $count, $categories];
    }

    /**
     * @param  list<string>  $bucketKeys
     * @param  Collection<int, object>  $rows
     * @return list<array{period: string, amount: string, count: int}>
     */
    private function buildChartPoints(
        array $bucketKeys,
        Collection $rows,
        int $currencyId,
        string $groupBy,
    ): array {
        $buckets = [];

        foreach ($bucketKeys as $key) {
            $buckets[$key] = [
                'amount' => '0.00',
                'count' => 0,
            ];
        }

        foreach ($rows as $row) {
            if ((int) $row->currency_id !== $currencyId) {
                continue;
            }

            $key = $this->bucketKey((string) $row->transaction_day, $groupBy);

            if (! array_key_exists($key, $buckets)) {
                continue;
            }

            $buckets[$key]['amount'] = $this->addAmounts(
                $buckets[$key]['amount'],
                $this->formatAmount($row->aggregate_total),
            );
            $buckets[$key]['count'] += (int) $row->aggregate_count;
        }

        $points = [];

        foreach ($buckets as $period => $bucket) {
            $points[] = [
                'period' => (string) $period,
                'amount' => $bucket['amount'],
                'count' => $bucket['count'],
            ];
        }

        return $points;
    }

    private function bucketKey(string $day, string $groupBy): string
    {
        return match ($groupBy) {
            'year' => substr($day, 0, 4),
            'month' => substr($day, 0, 7),
            default => substr($day, 0, 10),
        };
    }

    /**
     * @param  list<array{period: string, amount: string, count: int}>  $points
     */
    private function pointsHaveData(array $points): bool
    {
        foreach ($points as $point) {
            if ($point['count'] > 0) {
                return true;
            }
        }

        return false;
    }

    /**
     * @return array<string, mixed>
     */
    private function currencyPayload(Currency $currency): array
    {
        return [
            'code' => $currency->code,
            'name' => $currency->name,
            'symbol' => $currency->symbol,
            'decimal_places' => $currency->decimal_places,
        ];
    }

    private function formatAmount(mixed $value): string
    {
        if ($value === null || $value === '') {
            return '0.00';
        }

        // SQLite renvoie les agrégats numériques sous forme de float : on les
        // formate explicitement pour éviter la notation scientifique.
        if (is_float($value)) {
            $value = number_format($value, 2, '.', '');
        }

        return (string) BigDecimal::of((string) $value)->toScale(2, RoundingMode::HalfUp);
    }

    private function addAmounts(string $left, string $right): string
    {
        return (string) BigDecimal::of($left)
            ->plus(BigDecimal::of($right))
            ->toScale(2, RoundingMode::HalfUp);
    }

    private function subtractAmounts(string $left, string $right): string
    {
        return (string) BigDecimal::of($left)
            ->minus(BigDecimal::of($right))
            ->toScale(2, RoundingMode::HalfUp);
    }
}
