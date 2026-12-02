<?php

namespace App\Services;

use App\Models\Contribution;
use App\Models\Currency;
use App\Models\Expense;
use App\Models\ParishSetting;
use App\Models\User;
use App\Support\ReportPeriod;
use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Collection;

/**
 * Construction en lecture seule du rapport financier.
 *
 * Le service ne modifie aucune donnée. Il applique les mêmes règles que le
 * Dashboard et les modules financiers : seules les transactions `active` sont
 * comptabilisées, les montants sont additionnés avec une arithmétique décimale
 * exacte et les devises ne sont jamais mélangées ni converties.
 */
final class FinancialReportService
{
    private const ZERO = '0.00';

    /**
     * @return array<string, mixed>
     */
    public function build(
        User $user,
        ReportPeriod $period,
        ?string $currencyCode,
        bool $includeDetails,
    ): array {
        $currencies = $this->resolveCurrencies($period, $currencyCode);
        $currencyIds = $currencies
            ->map(fn (Currency $currency): int => (int) $currency->id)
            ->values()
            ->all();

        $contributionRows = $currencyIds === []
            ? collect()
            : $this->contributionCategoryTotals($period, $currencyIds);

        $expenseRows = $currencyIds === []
            ? collect()
            : $this->expenseCategoryTotals($period, $currencyIds);

        $details = $includeDetails && $currencyIds !== []
            ? $this->operationDetails($period, $currencyIds)
            : null;

        $sections = [];
        $hasData = false;

        foreach ($currencies as $currency) {
            $currencyContributions = $this->categoryBreakdown(
                $contributionRows->filter(
                    fn (object $row): bool => (int) $row->currency_id === (int) $currency->id,
                ),
            );

            $currencyExpenses = $this->categoryBreakdown(
                $expenseRows->filter(
                    fn (object $row): bool => (int) $row->currency_id === (int) $currency->id,
                ),
            );

            $sectionHasData = $currencyContributions['count'] > 0 || $currencyExpenses['count'] > 0;
            $hasData = $hasData || $sectionHasData;

            $section = [
                'currency' => [
                    'code' => $currency->code,
                    'name' => $currency->name,
                    'symbol' => $currency->symbol,
                    'decimal_places' => $currency->decimal_places,
                ],
                'has_data' => $sectionHasData,
                'contributions' => $currencyContributions,
                'expenses' => $currencyExpenses,
                'balance' => $this->subtractAmounts($currencyContributions['total'], $currencyExpenses['total']),
            ];

            if ($details !== null) {
                $section['details'] = [
                    'contributions' => $details['contributions']
                        ->filter(fn (array $row): bool => $row['currency_id'] === (int) $currency->id)
                        ->values()
                        ->all(),
                    'expenses' => $details['expenses']
                        ->filter(fn (array $row): bool => $row['currency_id'] === (int) $currency->id)
                        ->values()
                        ->all(),
                ];
            }

            $sections[] = $section;
        }

        $generatedAt = CarbonImmutable::now('UTC');

        return [
            'parish' => $this->parishIdentity(),
            'period' => $period->toArray(),
            'generated_at' => $generatedAt->toIso8601String(),
            'generated_at_label' => $generatedAt->format('d/m/Y à H:i').' UTC',
            'generated_by' => [
                'name' => $user->name,
                'username' => $user->username,
            ],
            'include_details' => $includeDetails,
            'currencies' => $sections,
            'has_data' => $hasData,
        ];
    }

    /**
     * @return Collection<int, Currency>
     */
    private function resolveCurrencies(ReportPeriod $period, ?string $currencyCode): Collection
    {
        if ($currencyCode !== null && $currencyCode !== '') {
            return Currency::query()
                ->where('code', $currencyCode)
                ->orderBy('code')
                ->get();
        }

        $usedCurrencyIds = Contribution::query()
            ->where('status', Contribution::STATUS_ACTIVE)
            ->whereBetween('contributed_at', [$period->start, $period->end])
            ->distinct()
            ->pluck('currency_id')
            ->merge(
                Expense::query()
                    ->where('status', Expense::STATUS_ACTIVE)
                    ->whereBetween('spent_at', [$period->start, $period->end])
                    ->distinct()
                    ->pluck('currency_id'),
            )
            ->map(fn (mixed $id): int => (int) $id)
            ->unique()
            ->values()
            ->all();

        return Currency::query()
            ->where(function (Builder $query) use ($usedCurrencyIds): void {
                $query->where('is_active', true);

                if ($usedCurrencyIds !== []) {
                    $query->orWhereIn('id', $usedCurrencyIds);
                }
            })
            ->orderBy('code')
            ->get();
    }

    /**
     * @return array<string, mixed>
     */
    private function parishIdentity(): array
    {
        $settings = ParishSetting::query()->orderBy('id')->first();

        return [
            'name' => $settings?->parish_name ?: (string) config('app.name', 'Paroisse360'),
            'address' => $settings?->address,
            'phone' => $settings?->phone,
            'email' => $settings?->email,
        ];
    }

    /**
     * @param  list<int>  $currencyIds
     * @return Collection<int, object>
     */
    private function contributionCategoryTotals(ReportPeriod $period, array $currencyIds): Collection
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
    private function expenseCategoryTotals(ReportPeriod $period, array $currencyIds): Collection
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
     * @param  Collection<int, object>  $rows
     * @return array{total: string, count: int, by_category: list<array<string, mixed>>}
     */
    private function categoryBreakdown(Collection $rows): array
    {
        $total = self::ZERO;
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

        return [
            'total' => $total,
            'count' => $count,
            'by_category' => $categories,
        ];
    }

    /**
     * @param  list<int>  $currencyIds
     * @return array{contributions: Collection<int, array<string, mixed>>, expenses: Collection<int, array<string, mixed>>}
     */
    private function operationDetails(ReportPeriod $period, array $currencyIds): array
    {
        $contributions = Contribution::query()
            ->with([
                'category:id,name,slug',
                'member:id,first_name,last_name,post_name,member_number',
            ])
            ->where('status', Contribution::STATUS_ACTIVE)
            ->whereBetween('contributed_at', [$period->start, $period->end])
            ->whereIn('currency_id', $currencyIds)
            ->orderBy('contributed_at')
            ->orderBy('id')
            ->get()
            ->map(fn (Contribution $contribution): array => [
                'currency_id' => (int) $contribution->currency_id,
                'reference' => $contribution->reference,
                'date' => $contribution->contributed_at?->utc()->format('Y-m-d'),
                'category' => $contribution->category?->name,
                'designation' => $this->memberFullName($contribution),
                'payment_method' => $contribution->payment_method,
                'amount' => $this->formatAmount($contribution->amount),
            ]);

        $expenses = Expense::query()
            ->with(['category:id,name,slug'])
            ->where('status', Expense::STATUS_ACTIVE)
            ->whereBetween('spent_at', [$period->start, $period->end])
            ->whereIn('currency_id', $currencyIds)
            ->orderBy('spent_at')
            ->orderBy('id')
            ->get()
            ->map(fn (Expense $expense): array => [
                'currency_id' => (int) $expense->currency_id,
                'reference' => $expense->reference,
                'date' => $expense->spent_at?->utc()->format('Y-m-d'),
                'category' => $expense->category?->name,
                'designation' => $expense->label,
                'payment_method' => $expense->payment_method,
                'amount' => $this->formatAmount($expense->amount),
            ]);

        return [
            'contributions' => $contributions,
            'expenses' => $expenses,
        ];
    }

    private function memberFullName(Contribution $contribution): ?string
    {
        if (! $contribution->member) {
            return null;
        }

        $fullName = trim(collect([
            $contribution->member->last_name,
            $contribution->member->post_name,
            $contribution->member->first_name,
        ])->filter()->implode(' '));

        return $fullName !== '' ? $fullName : null;
    }

    private function formatAmount(mixed $value): string
    {
        if ($value === null || $value === '') {
            return self::ZERO;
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
