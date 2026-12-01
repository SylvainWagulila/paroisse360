<?php

namespace Tests\Feature\Api\V1;

use App\Models\Contribution;
use App\Models\ContributionCategory;
use App\Models\Currency;
use App\Models\Event;
use App\Models\Expense;
use App\Models\ExpenseCategory;
use App\Models\Member;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Spatie\Permission\Models\Role;
use Tests\TestCase;

class DashboardTest extends TestCase
{
    use RefreshDatabase;

    private function createUserWithRole(string $role, bool $active = true): User
    {
        $this->seed();

        $user = User::factory()->create([
            'is_active' => $active,
        ]);
        $user->syncRoles([$role]);

        return $user;
    }

    private function token(User $user): string
    {
        return $user->createToken('mobile')->plainTextToken;
    }

    private function seededCurrency(string $code): Currency
    {
        return Currency::query()->where('code', $code)->firstOrFail();
    }

    private function contributionCategory(string $slug): ContributionCategory
    {
        return ContributionCategory::query()->where('slug', $slug)->firstOrFail();
    }

    private function expenseCategory(string $slug): ExpenseCategory
    {
        return ExpenseCategory::query()->where('slug', $slug)->firstOrFail();
    }

    /**
     * @return array{0: CarbonImmutable, 1: CarbonImmutable}
     */
    private function previousMonthBounds(): array
    {
        $start = CarbonImmutable::now('UTC')->startOfMonth()->subMonthNoOverflow();

        return [$start, $start->endOfMonth()];
    }

    /**
     * @param  array<string, mixed>  $attributes
     */
    private function createContribution(User $actor, array $attributes): Contribution
    {
        return Contribution::factory()->create(array_merge([
            'member_id' => null,
            'event_id' => null,
            'recorded_by' => $actor->id,
            'status' => Contribution::STATUS_ACTIVE,
        ], $attributes));
    }

    /**
     * @param  array<string, mixed>  $attributes
     */
    private function createExpense(User $actor, array $attributes): Expense
    {
        return Expense::factory()->create(array_merge([
            'event_id' => null,
            'recorded_by' => $actor->id,
            'status' => Expense::STATUS_ACTIVE,
        ], $attributes));
    }

    public function test_summary_returns_members_events_and_financial_indicators_per_currency(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $this->token($user);

        [$periodStart] = $this->previousMonthBounds();
        $previousStart = $periodStart->subMonthNoOverflow();

        $usd = $this->seededCurrency('USD');
        $cdf = $this->seededCurrency('CDF');
        $tithe = $this->contributionCategory('tithe');
        $offering = $this->contributionCategory('ordinary_offering');
        $operations = $this->expenseCategory('operations');

        Member::factory()->create([
            'registration_date' => $periodStart->addDays(4),
            'status' => Member::STATUS_ACTIVE,
        ]);
        Member::factory()->create([
            'registration_date' => $periodStart->addDays(9),
            'status' => Member::STATUS_ACTIVE,
        ]);
        Member::factory()->archived()->create([
            'registration_date' => $periodStart->addDays(2),
        ]);
        Member::factory()->create([
            'registration_date' => $previousStart->addDays(3),
            'status' => Member::STATUS_ACTIVE,
        ]);

        Event::factory()->create([
            'starts_at' => $periodStart->addDays(5)->setTime(10, 0),
            'status' => Event::STATUS_PLANNED,
        ]);
        Event::factory()->create([
            'starts_at' => $periodStart->addDays(6)->setTime(10, 0),
            'status' => Event::STATUS_PLANNED,
        ]);
        Event::factory()->create([
            'starts_at' => $periodStart->addDays(7)->setTime(10, 0),
            'status' => Event::STATUS_IN_PROGRESS,
        ]);
        Event::factory()->create([
            'starts_at' => $periodStart->addDays(8)->setTime(10, 0),
            'status' => Event::STATUS_FINISHED,
        ]);
        Event::factory()->create([
            'starts_at' => $periodStart->addDays(9)->setTime(10, 0),
            'status' => Event::STATUS_CANCELLED,
        ]);

        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '100.00',
            'contributed_at' => $periodStart->addDays(3)->setTime(9, 0),
        ]);
        $this->createContribution($user, [
            'category_id' => $offering->id,
            'currency_id' => $usd->id,
            'amount' => '50.25',
            'contributed_at' => $periodStart->addDays(7)->setTime(9, 0),
        ]);
        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '999.99',
            'contributed_at' => $periodStart->addDays(8)->setTime(9, 0),
            'status' => Contribution::STATUS_CANCELLED,
        ]);
        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $cdf->id,
            'amount' => '50000.00',
            'contributed_at' => $periodStart->addDays(4)->setTime(9, 0),
        ]);

        $this->createExpense($user, [
            'category_id' => $operations->id,
            'currency_id' => $usd->id,
            'amount' => '30.00',
            'spent_at' => $periodStart->addDays(5)->setTime(9, 0),
        ]);
        $this->createExpense($user, [
            'category_id' => $operations->id,
            'currency_id' => $usd->id,
            'amount' => '500.00',
            'spent_at' => $periodStart->addDays(6)->setTime(9, 0),
            'status' => Expense::STATUS_CANCELLED,
        ]);
        $this->createExpense($user, [
            'category_id' => $operations->id,
            'currency_id' => $cdf->id,
            'amount' => '20000.00',
            'spent_at' => $periodStart->addDays(5)->setTime(9, 0),
        ]);

        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '80.00',
            'contributed_at' => $previousStart->addDays(3)->setTime(9, 0),
        ]);
        $this->createExpense($user, [
            'category_id' => $operations->id,
            'currency_id' => $usd->id,
            'amount' => '20.00',
            'spent_at' => $previousStart->addDays(4)->setTime(9, 0),
        ]);

        $response = $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary?period=previous_month');

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.period.key', 'previous_month')
            ->assertJsonPath('data.period.timezone', 'UTC')
            ->assertJsonPath('data.access.members', true)
            ->assertJsonPath('data.access.events', true)
            ->assertJsonPath('data.access.contributions', true)
            ->assertJsonPath('data.access.expenses', true)
            ->assertJsonPath('data.members.total', 4)
            ->assertJsonPath('data.members.active', 3)
            ->assertJsonPath('data.members.archived', 1)
            ->assertJsonPath('data.members.new_in_period', 3)
            ->assertJsonPath('data.events.upcoming', 0)
            ->assertJsonPath('data.events.in_period', 5)
            ->assertJsonPath('data.events.by_status.planned', 2)
            ->assertJsonPath('data.events.by_status.in_progress', 1)
            ->assertJsonPath('data.events.by_status.finished', 1)
            ->assertJsonPath('data.events.by_status.cancelled', 1);

        $currencies = collect($response->json('data.finances.currencies'));
        $this->assertCount(2, $currencies);

        $usdEntry = $currencies->firstWhere('currency.code', 'USD');
        $this->assertNotNull($usdEntry);
        $this->assertSame('150.25', $usdEntry['contributions']['total']);
        $this->assertSame(2, $usdEntry['contributions']['count']);
        $this->assertSame('30.00', $usdEntry['expenses']['total']);
        $this->assertSame(1, $usdEntry['expenses']['count']);
        $this->assertSame('120.25', $usdEntry['balance']);
        $this->assertSame('80.00', $usdEntry['previous']['contributions']['total']);
        $this->assertSame(1, $usdEntry['previous']['contributions']['count']);
        $this->assertSame('20.00', $usdEntry['previous']['expenses']['total']);
        $this->assertSame('60.00', $usdEntry['previous']['balance']);
        $this->assertSame('70.25', $usdEntry['change']['contributions']);
        $this->assertSame('10.00', $usdEntry['change']['expenses']);
        $this->assertSame('60.25', $usdEntry['change']['balance']);
        $this->assertTrue($usdEntry['has_data']);

        $this->assertSame(
            ['Dîme', 'Offrande ordinaire'],
            array_column($usdEntry['contributions']['by_category'], 'name'),
        );
        $this->assertSame('100.00', $usdEntry['contributions']['by_category'][0]['total']);
        $this->assertSame('50.25', $usdEntry['contributions']['by_category'][1]['total']);

        $cdfEntry = $currencies->firstWhere('currency.code', 'CDF');
        $this->assertNotNull($cdfEntry);
        $this->assertSame('50000.00', $cdfEntry['contributions']['total']);
        $this->assertSame('20000.00', $cdfEntry['expenses']['total']);
        $this->assertSame('30000.00', $cdfEntry['balance']);
        $this->assertSame('0.00', $cdfEntry['previous']['contributions']['total']);
        $this->assertSame(0, $cdfEntry['previous']['contributions']['count']);
        $this->assertSame('0.00', $cdfEntry['previous']['balance']);
        $this->assertSame('50000.00', $cdfEntry['change']['contributions']);
        $this->assertSame('20000.00', $cdfEntry['change']['expenses']);
        $this->assertSame('30000.00', $cdfEntry['change']['balance']);
        $this->assertTrue($cdfEntry['has_data']);
    }

    public function test_summary_can_be_filtered_by_currency_without_mixing_currencies(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $this->token($user);

        [$periodStart] = $this->previousMonthBounds();
        $usd = $this->seededCurrency('USD');
        $cdf = $this->seededCurrency('CDF');
        $tithe = $this->contributionCategory('tithe');
        $operations = $this->expenseCategory('operations');

        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '25.00',
            'contributed_at' => $periodStart->addDays(2)->setTime(9, 0),
        ]);
        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $cdf->id,
            'amount' => '7000.00',
            'contributed_at' => $periodStart->addDays(2)->setTime(9, 0),
        ]);
        $this->createExpense($user, [
            'category_id' => $operations->id,
            'currency_id' => $usd->id,
            'amount' => '5.00',
            'spent_at' => $periodStart->addDays(3)->setTime(9, 0),
        ]);

        $response = $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary?period=previous_month&currency_code=usd');

        $response->assertOk()
            ->assertJsonCount(1, 'data.finances.currencies')
            ->assertJsonPath('data.finances.currencies.0.currency.code', 'USD')
            ->assertJsonPath('data.finances.currencies.0.contributions.total', '25.00')
            ->assertJsonPath('data.finances.currencies.0.expenses.total', '5.00')
            ->assertJsonPath('data.finances.currencies.0.balance', '20.00');
    }

    public function test_charts_aggregate_by_day_month_and_year_and_exclude_cancelled_transactions(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $this->token($user);

        [$periodStart] = $this->previousMonthBounds();
        $usd = $this->seededCurrency('USD');
        $cdf = $this->seededCurrency('CDF');
        $tithe = $this->contributionCategory('tithe');
        $operations = $this->expenseCategory('operations');

        $dayFive = $periodStart->addDays(4)->startOfDay();
        $daySix = $periodStart->addDays(5)->startOfDay();
        $dayTwelve = $periodStart->addDays(11)->startOfDay();

        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '10.00',
            'contributed_at' => $dayFive->setTime(9, 0),
        ]);
        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '5.00',
            'contributed_at' => $dayFive->setTime(15, 0),
        ]);
        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '20.00',
            'contributed_at' => $dayTwelve->setTime(10, 0),
        ]);
        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '777.00',
            'contributed_at' => $dayFive->setTime(11, 0),
            'status' => Contribution::STATUS_CANCELLED,
        ]);
        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $cdf->id,
            'amount' => '1000.00',
            'contributed_at' => $dayFive->setTime(11, 0),
        ]);

        $this->createExpense($user, [
            'category_id' => $operations->id,
            'currency_id' => $usd->id,
            'amount' => '4.00',
            'spent_at' => $daySix->setTime(12, 0),
        ]);
        $this->createExpense($user, [
            'category_id' => $operations->id,
            'currency_id' => $usd->id,
            'amount' => '999.00',
            'spent_at' => $daySix->setTime(13, 0),
            'status' => Expense::STATUS_CANCELLED,
        ]);
        $this->createExpense($user, [
            'category_id' => $operations->id,
            'currency_id' => $cdf->id,
            'amount' => '300.00',
            'spent_at' => $daySix->setTime(12, 0),
        ]);

        $monthly = $this->withToken($token)
            ->getJson('/api/v1/dashboard/charts?period=previous_month&group_by=month');

        $monthly->assertOk()
            ->assertJsonPath('data.group_by', 'month')
            ->assertJsonPath('data.has_data', true)
            ->assertJsonCount(2, 'data.currencies');

        $usdMonthly = collect($monthly->json('data.currencies'))->firstWhere('currency.code', 'USD');
        $this->assertNotNull($usdMonthly);
        $this->assertCount(1, $usdMonthly['contributions']);
        $this->assertSame($periodStart->format('Y-m'), $usdMonthly['contributions'][0]['period']);
        $this->assertSame('35.00', $usdMonthly['contributions'][0]['amount']);
        $this->assertSame(3, $usdMonthly['contributions'][0]['count']);
        $this->assertSame('4.00', $usdMonthly['expenses'][0]['amount']);
        $this->assertSame(1, $usdMonthly['expenses'][0]['count']);
        $this->assertTrue($usdMonthly['has_data']);

        $cdfMonthly = collect($monthly->json('data.currencies'))->firstWhere('currency.code', 'CDF');
        $this->assertNotNull($cdfMonthly);
        $this->assertSame('1000.00', $cdfMonthly['contributions'][0]['amount']);
        $this->assertSame('300.00', $cdfMonthly['expenses'][0]['amount']);

        $daily = $this->withToken($token)
            ->getJson('/api/v1/dashboard/charts?period=previous_month&group_by=day');

        $daily->assertOk()
            ->assertJsonPath('data.group_by', 'day');

        $usdDaily = collect($daily->json('data.currencies'))->firstWhere('currency.code', 'USD');
        $this->assertNotNull($usdDaily);
        $this->assertCount($periodStart->daysInMonth, $usdDaily['contributions']);

        $dayFivePoint = collect($usdDaily['contributions'])->firstWhere('period', $dayFive->format('Y-m-d'));
        $this->assertNotNull($dayFivePoint);
        $this->assertSame('15.00', $dayFivePoint['amount']);
        $this->assertSame(2, $dayFivePoint['count']);

        $dayTwelvePoint = collect($usdDaily['contributions'])->firstWhere('period', $dayTwelve->format('Y-m-d'));
        $this->assertNotNull($dayTwelvePoint);
        $this->assertSame('20.00', $dayTwelvePoint['amount']);
        $this->assertSame(1, $dayTwelvePoint['count']);

        $emptyDayPoint = collect($usdDaily['contributions'])->firstWhere('period', $periodStart->format('Y-m-d'));
        $this->assertNotNull($emptyDayPoint);
        $this->assertSame('0.00', $emptyDayPoint['amount']);
        $this->assertSame(0, $emptyDayPoint['count']);

        $daySixExpense = collect($usdDaily['expenses'])->firstWhere('period', $daySix->format('Y-m-d'));
        $this->assertNotNull($daySixExpense);
        $this->assertSame('4.00', $daySixExpense['amount']);
        $this->assertSame(1, $daySixExpense['count']);

        $yearly = $this->withToken($token)
            ->getJson('/api/v1/dashboard/charts?period=previous_month&group_by=year');

        $yearly->assertOk()
            ->assertJsonPath('data.group_by', 'year')
            ->assertJsonPath('data.currencies.0.contributions.0.period', $periodStart->format('Y'));

        $defaultGrouping = $this->withToken($token)
            ->getJson('/api/v1/dashboard/charts?period=previous_month');

        $defaultGrouping->assertOk()
            ->assertJsonPath('data.group_by', 'month');
    }

    public function test_charts_can_be_filtered_by_currency(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $this->token($user);

        [$periodStart] = $this->previousMonthBounds();
        $usd = $this->seededCurrency('USD');
        $cdf = $this->seededCurrency('CDF');
        $tithe = $this->contributionCategory('tithe');
        $operations = $this->expenseCategory('operations');

        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '15.00',
            'contributed_at' => $periodStart->addDays(2)->setTime(9, 0),
        ]);
        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $cdf->id,
            'amount' => '1500.00',
            'contributed_at' => $periodStart->addDays(2)->setTime(9, 0),
        ]);
        $this->createExpense($user, [
            'category_id' => $operations->id,
            'currency_id' => $cdf->id,
            'amount' => '500.00',
            'spent_at' => $periodStart->addDays(2)->setTime(9, 0),
        ]);

        $response = $this->withToken($token)
            ->getJson('/api/v1/dashboard/charts?period=previous_month&currency_code=CDF&group_by=month');

        $response->assertOk()
            ->assertJsonCount(1, 'data.currencies')
            ->assertJsonPath('data.currencies.0.currency.code', 'CDF')
            ->assertJsonPath('data.currencies.0.contributions.0.amount', '1500.00')
            ->assertJsonPath('data.currencies.0.expenses.0.amount', '500.00')
            ->assertJsonPath('data.has_data', true);
    }

    public function test_recent_activities_include_active_and_cancelled_transactions_ordered_by_business_date(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $this->token($user);

        $usd = $this->seededCurrency('USD');
        $tithe = $this->contributionCategory('tithe');
        $operations = $this->expenseCategory('operations');

        $olderContribution = $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '10.00',
            'contributed_at' => CarbonImmutable::now('UTC')->subDays(3),
        ]);
        $newerContribution = $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '20.00',
            'contributed_at' => CarbonImmutable::now('UTC')->subDay(),
            'status' => Contribution::STATUS_CANCELLED,
        ]);
        $olderExpense = $this->createExpense($user, [
            'category_id' => $operations->id,
            'currency_id' => $usd->id,
            'amount' => '5.00',
            'spent_at' => CarbonImmutable::now('UTC')->subDays(2),
        ]);
        $newerExpense = $this->createExpense($user, [
            'category_id' => $operations->id,
            'currency_id' => $usd->id,
            'amount' => '6.00',
            'spent_at' => CarbonImmutable::now('UTC')->subHours(6),
            'status' => Expense::STATUS_CANCELLED,
        ]);

        $response = $this->withToken($token)
            ->getJson('/api/v1/dashboard/recent-activities?limit=5');

        $response->assertOk()
            ->assertJsonPath('data.access.contributions', true)
            ->assertJsonPath('data.access.expenses', true)
            ->assertJsonCount(2, 'data.contributions')
            ->assertJsonCount(2, 'data.expenses')
            ->assertJsonPath('data.contributions.0.id', $newerContribution->id)
            ->assertJsonPath('data.contributions.0.status', Contribution::STATUS_CANCELLED)
            ->assertJsonPath('data.contributions.1.id', $olderContribution->id)
            ->assertJsonPath('data.contributions.1.status', Contribution::STATUS_ACTIVE)
            ->assertJsonPath('data.expenses.0.id', $newerExpense->id)
            ->assertJsonPath('data.expenses.0.status', Expense::STATUS_CANCELLED)
            ->assertJsonPath('data.expenses.1.id', $olderExpense->id)
            ->assertJsonPath('data.expenses.1.status', Expense::STATUS_ACTIVE);

        $limited = $this->withToken($token)
            ->getJson('/api/v1/dashboard/recent-activities?limit=1');

        $limited->assertOk()
            ->assertJsonCount(1, 'data.contributions')
            ->assertJsonCount(1, 'data.expenses')
            ->assertJsonPath('data.contributions.0.id', $newerContribution->id)
            ->assertJsonPath('data.expenses.0.id', $newerExpense->id);
    }

    public function test_upcoming_events_are_non_cancelled_future_events_ordered_by_start_date(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $this->token($user);

        Event::factory()->create([
            'starts_at' => CarbonImmutable::now('UTC')->subDays(2),
            'status' => Event::STATUS_PLANNED,
        ]);

        $laterPlanned = Event::factory()->create([
            'starts_at' => CarbonImmutable::now('UTC')->addDays(2),
            'status' => Event::STATUS_PLANNED,
        ]);
        $soonest = Event::factory()->create([
            'starts_at' => CarbonImmutable::now('UTC')->addDay(),
            'status' => Event::STATUS_IN_PROGRESS,
        ]);
        $finished = Event::factory()->create([
            'starts_at' => CarbonImmutable::now('UTC')->addDays(5),
            'status' => Event::STATUS_FINISHED,
        ]);
        $cancelled = Event::factory()->create([
            'starts_at' => CarbonImmutable::now('UTC')->addDays(3),
            'status' => Event::STATUS_CANCELLED,
        ]);

        $response = $this->withToken($token)
            ->getJson('/api/v1/dashboard/upcoming-events?limit=5');

        $response->assertOk()
            ->assertJsonCount(3, 'data.events')
            ->assertJsonPath('data.events.0.id', $soonest->id)
            ->assertJsonPath('data.events.1.id', $laterPlanned->id)
            ->assertJsonPath('data.events.2.id', $finished->id);

        $ids = array_column($response->json('data.events'), 'id');
        $this->assertNotContains($cancelled->id, $ids);

        $limited = $this->withToken($token)
            ->getJson('/api/v1/dashboard/upcoming-events?limit=2');

        $limited->assertOk()
            ->assertJsonCount(2, 'data.events')
            ->assertJsonPath('data.events.0.id', $soonest->id)
            ->assertJsonPath('data.events.1.id', $laterPlanned->id);
    }

    public function test_summary_supports_partial_access_without_financial_permissions(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $this->token($user);

        Member::factory()->count(2)->create();

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary')
            ->assertOk()
            ->assertJsonPath('data.access.members', true)
            ->assertJsonPath('data.access.events', true)
            ->assertJsonPath('data.access.contributions', false)
            ->assertJsonPath('data.access.expenses', false)
            ->assertJsonPath('data.members.total', 2)
            ->assertJsonMissingPath('data.finances');

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/charts')
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/recent-activities')
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/upcoming-events')
            ->assertOk();
    }

    public function test_financial_permissions_can_be_partial(): void
    {
        $this->seed();

        $role = Role::create(['name' => 'lecteur_contributions', 'guard_name' => 'web']);
        $role->syncPermissions(['dashboard.view', 'contributions.view']);

        $user = User::factory()->create(['is_active' => true]);
        $user->assignRole($role);
        $token = $this->token($user);

        [$periodStart] = $this->previousMonthBounds();
        $usd = $this->seededCurrency('USD');
        $tithe = $this->contributionCategory('tithe');

        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '42.00',
            'contributed_at' => $periodStart->addDays(2)->setTime(9, 0),
        ]);

        $summary = $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary?period=previous_month');

        $summary->assertOk()
            ->assertJsonPath('data.access.contributions', true)
            ->assertJsonPath('data.access.expenses', false);

        $usdSummary = collect($summary->json('data.finances.currencies'))
            ->firstWhere('currency.code', 'USD');
        $this->assertNotNull($usdSummary);
        $this->assertSame('42.00', $usdSummary['contributions']['total']);
        $this->assertArrayNotHasKey('expenses', $usdSummary);
        $this->assertArrayNotHasKey('balance', $usdSummary);

        $charts = $this->withToken($token)
            ->getJson('/api/v1/dashboard/charts?period=previous_month&group_by=month');

        $charts->assertOk();

        $usdCharts = collect($charts->json('data.currencies'))->firstWhere('currency.code', 'USD');
        $this->assertNotNull($usdCharts);
        $this->assertSame('42.00', $usdCharts['contributions'][0]['amount']);
        $this->assertArrayNotHasKey('expenses', $usdCharts);

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/recent-activities')
            ->assertOk()
            ->assertJsonPath('data.access.contributions', true)
            ->assertJsonPath('data.access.expenses', false)
            ->assertJsonCount(1, 'data.contributions')
            ->assertJsonMissingPath('data.expenses');

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/upcoming-events')
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_dashboard_endpoints_require_dashboard_view_permission(): void
    {
        $this->seed();

        $role = Role::create(['name' => 'sans_dashboard', 'guard_name' => 'web']);
        $user = User::factory()->create(['is_active' => true]);
        $user->assignRole($role);
        $token = $this->token($user);

        foreach ([
            '/api/v1/dashboard/summary',
            '/api/v1/dashboard/charts',
            '/api/v1/dashboard/recent-activities',
            '/api/v1/dashboard/upcoming-events',
        ] as $uri) {
            $this->withToken($token)
                ->getJson($uri)
                ->assertStatus(403)
                ->assertJsonPath('code', 'FORBIDDEN');
        }
    }

    public function test_dashboard_validation_rejects_invalid_periods_currencies_and_limits(): void
    {
        $user = $this->createUserWithRole('admin_paroisse');
        $token = $this->token($user);

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary?period=invalid')
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_ERROR')
            ->assertJsonValidationErrors(['period']);

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary?period=custom')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['start_date', 'end_date']);

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary?period=custom&start_date=2026-01-31&end_date=2026-01-01')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['end_date']);

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary?period=custom&start_date=2024-01-01&end_date=2026-01-01')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['end_date']);

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary?period=custom&start_date=not-a-date&end_date=2026-01-31')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['start_date']);

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary?period=current_month&start_date=2026-01-01&end_date=2026-01-31')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['start_date', 'end_date']);

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary?currency_code=US')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['currency_code']);

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary?currency_code=ZZZ')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['currency_code']);

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/charts?group_by=week')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['group_by']);

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/recent-activities?limit=0')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['limit']);

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/recent-activities?limit=21')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['limit']);

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/upcoming-events?limit=0')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['limit']);
    }

    public function test_custom_period_bounds_are_inclusive_and_inferred_from_dates(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $this->token($user);

        $usd = $this->seededCurrency('USD');
        $tithe = $this->contributionCategory('tithe');

        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '10.00',
            'contributed_at' => '2026-02-01 00:00:00',
        ]);
        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '20.00',
            'contributed_at' => '2026-02-28 23:59:59',
        ]);
        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '100.00',
            'contributed_at' => '2026-01-31 23:59:59',
        ]);
        $this->createContribution($user, [
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'amount' => '200.00',
            'contributed_at' => '2026-03-01 00:00:00',
        ]);

        $response = $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary?start_date=2026-02-01&end_date=2026-02-28');

        $response->assertOk()
            ->assertJsonPath('data.period.key', 'custom')
            ->assertJsonPath('data.period.start', '2026-02-01T00:00:00+00:00')
            ->assertJsonPath('data.period.end', '2026-02-28T23:59:59+00:00')
            ->assertJsonPath('data.period.timezone', 'UTC');

        $usdEntry = collect($response->json('data.finances.currencies'))
            ->firstWhere('currency.code', 'USD');

        $this->assertNotNull($usdEntry);
        $this->assertSame('30.00', $usdEntry['contributions']['total']);
        $this->assertSame(2, $usdEntry['contributions']['count']);
    }

    public function test_dashboard_returns_empty_structures_when_no_data_exists(): void
    {
        $user = $this->createUserWithRole('admin_paroisse');
        $token = $this->token($user);

        $summary = $this->withToken($token)
            ->getJson('/api/v1/dashboard/summary');

        $summary->assertOk()
            ->assertJsonPath('data.members.total', 0)
            ->assertJsonPath('data.members.active', 0)
            ->assertJsonPath('data.members.archived', 0)
            ->assertJsonPath('data.members.new_in_period', 0)
            ->assertJsonPath('data.events.upcoming', 0)
            ->assertJsonPath('data.events.in_period', 0)
            ->assertJsonPath('data.events.by_status.planned', 0)
            ->assertJsonPath('data.events.by_status.in_progress', 0)
            ->assertJsonPath('data.events.by_status.finished', 0)
            ->assertJsonPath('data.events.by_status.cancelled', 0)
            ->assertJsonCount(2, 'data.finances.currencies');

        foreach ($summary->json('data.finances.currencies') as $entry) {
            $this->assertFalse($entry['has_data']);
            $this->assertSame('0.00', $entry['contributions']['total']);
            $this->assertSame('0.00', $entry['expenses']['total']);
            $this->assertSame('0.00', $entry['balance']);
        }

        $charts = $this->withToken($token)
            ->getJson('/api/v1/dashboard/charts');

        $charts->assertOk()
            ->assertJsonPath('data.has_data', false)
            ->assertJsonCount(2, 'data.currencies');

        foreach ($charts->json('data.currencies') as $entry) {
            $this->assertFalse($entry['has_data']);
            $this->assertSame('0.00', $entry['contributions'][0]['amount']);
            $this->assertSame(0, $entry['contributions'][0]['count']);
            $this->assertSame('0.00', $entry['expenses'][0]['amount']);
            $this->assertSame(0, $entry['expenses'][0]['count']);
        }

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/recent-activities')
            ->assertOk()
            ->assertJsonCount(0, 'data.contributions')
            ->assertJsonCount(0, 'data.expenses');

        $this->withToken($token)
            ->getJson('/api/v1/dashboard/upcoming-events')
            ->assertOk()
            ->assertJsonCount(0, 'data.events');
    }

    public function test_unauthenticated_users_are_rejected_on_all_dashboard_endpoints(): void
    {
        foreach ([
            '/api/v1/dashboard/summary',
            '/api/v1/dashboard/charts',
            '/api/v1/dashboard/recent-activities',
            '/api/v1/dashboard/upcoming-events',
        ] as $uri) {
            $this->getJson($uri)
                ->assertStatus(401)
                ->assertJsonPath('code', 'UNAUTHENTICATED');
        }
    }

    public function test_inactive_users_are_rejected_on_all_dashboard_endpoints(): void
    {
        $inactive = $this->createUserWithRole('admin_paroisse', active: false);
        $token = $this->token($inactive);

        foreach ([
            '/api/v1/dashboard/summary',
            '/api/v1/dashboard/charts',
            '/api/v1/dashboard/recent-activities',
            '/api/v1/dashboard/upcoming-events',
        ] as $uri) {
            $this->withToken($token)
                ->getJson($uri)
                ->assertStatus(403)
                ->assertJsonPath('code', 'ACCOUNT_INACTIVE');
        }
    }
}
