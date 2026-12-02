<?php

namespace Tests\Feature\Api\V1;

use App\Models\ActivityLog;
use App\Models\Contribution;
use App\Models\ContributionCategory;
use App\Models\Currency;
use App\Models\Expense;
use App\Models\ExpenseCategory;
use App\Models\Member;
use App\Models\User;
use App\Services\FinancialReportService;
use App\Support\ReportPeriod;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class FinancialReportTest extends TestCase
{
    use RefreshDatabase;

    private const START_DATE = '2026-11-01';

    private const END_DATE = '2026-11-30';

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed();
    }

    private function createUserWithRole(string $role, bool $active = true): User
    {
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

    /**
     * @param  array<string, mixed>  $query
     */
    private function reportRequest(User $user, array $query = []): TestResponse
    {
        $url = '/api/v1/reports/financial/pdf?'.http_build_query(array_merge([
            'start_date' => self::START_DATE,
            'end_date' => self::END_DATE,
        ], $query));

        return $this->withHeader('Authorization', 'Bearer '.$this->token($user))->get($url);
    }

    public function test_report_requires_authentication(): void
    {
        $response = $this->getJson(
            '/api/v1/reports/financial/pdf?start_date='.self::START_DATE.'&end_date='.self::END_DATE,
        );

        $response->assertUnauthorized();
        $response->assertJsonPath('code', 'UNAUTHENTICATED');
    }

    public function test_report_is_forbidden_without_export_permission(): void
    {
        $user = User::factory()->create(['is_active' => true]);
        $user->givePermissionTo('reports.financial.view');

        $response = $this->reportRequest($user);

        $response->assertForbidden();
        $response->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_report_is_forbidden_for_roles_without_financial_report_access(): void
    {
        $user = $this->createUserWithRole('responsable_activites');

        $this->reportRequest($user)->assertForbidden();
    }

    public function test_report_is_forbidden_for_inactive_accounts(): void
    {
        $user = $this->createUserWithRole('tresorier', active: false);

        $this->reportRequest($user)->assertForbidden();
        $this->assertDatabaseCount('activity_logs', 0);
    }

    public function test_treasurer_can_download_a_pdf_report_with_expected_headers(): void
    {
        $user = $this->createUserWithRole('tresorier');

        $response = $this->reportRequest($user, [
            'currency_code' => 'usd',
            'include_details' => 'true',
        ]);

        $response->assertOk();
        $response->assertHeader('Content-Type', 'application/pdf');
        $response->assertHeader(
            'Content-Disposition',
            'attachment; filename="rapport-financier_2026-11-01_2026-11-30_USD.pdf"',
        );
        $response->assertHeader('X-Content-Type-Options', 'nosniff');

        $content = $response->getContent();
        $this->assertIsString($content);
        $this->assertStringStartsWith('%PDF-', $content);
        $this->assertSame((string) strlen($content), $response->headers->get('Content-Length'));
    }

    public function test_report_generation_is_traced_in_activity_log(): void
    {
        $user = $this->createUserWithRole('tresorier');

        $this->reportRequest($user, ['currency_code' => 'USD'])->assertOk();

        $log = ActivityLog::query()->where('action', 'report.financial.generated')->first();

        $this->assertNotNull($log);
        $this->assertSame($user->id, $log->user_id);
        $this->assertSame(self::START_DATE, $log->metadata['period']['start']);
        $this->assertSame(self::END_DATE, $log->metadata['period']['end']);
        $this->assertSame('USD', $log->metadata['currency_code']);
        $this->assertFalse($log->metadata['include_details']);
    }

    public function test_report_can_be_generated_for_a_period_without_data(): void
    {
        $user = $this->createUserWithRole('tresorier');

        $response = $this->reportRequest($user, [
            'start_date' => '2025-01-01',
            'end_date' => '2025-01-31',
        ]);

        $response->assertOk();
        $this->assertStringStartsWith('%PDF-', (string) $response->getContent());
    }

    public function test_report_requires_both_period_dates(): void
    {
        $user = $this->createUserWithRole('tresorier');

        $response = $this->withHeader('Authorization', 'Bearer '.$this->token($user))
            ->getJson('/api/v1/reports/financial/pdf');

        $response->assertUnprocessable();
        $response->assertJsonValidationErrors(['start_date', 'end_date']);
    }

    public function test_report_rejects_an_end_date_before_the_start_date(): void
    {
        $user = $this->createUserWithRole('tresorier');

        $response = $this->reportRequest($user, [
            'start_date' => '2026-11-30',
            'end_date' => '2026-11-01',
        ]);

        $response->assertUnprocessable();
        $response->assertJsonPath('code', 'VALIDATION_ERROR');
        $response->assertJsonValidationErrors('end_date');
    }

    public function test_report_rejects_invalid_date_formats(): void
    {
        $user = $this->createUserWithRole('tresorier');

        $response = $this->reportRequest($user, [
            'start_date' => '01/11/2026',
            'end_date' => '2026-11-30',
        ]);

        $response->assertUnprocessable();
        $response->assertJsonValidationErrors('start_date');
    }

    public function test_report_rejects_a_period_longer_than_the_allowed_maximum(): void
    {
        $user = $this->createUserWithRole('tresorier');

        $response = $this->reportRequest($user, [
            'start_date' => '2026-01-01',
            'end_date' => '2027-01-02',
        ]);

        $response->assertUnprocessable();
        $response->assertJsonValidationErrors('end_date');
    }

    public function test_report_rejects_an_unknown_currency(): void
    {
        $user = $this->createUserWithRole('tresorier');

        $response = $this->reportRequest($user, ['currency_code' => 'EUR']);

        $response->assertUnprocessable();
        $response->assertJsonValidationErrors('currency_code');
    }

    public function test_report_rejects_an_invalid_include_details_value(): void
    {
        $user = $this->createUserWithRole('tresorier');

        $response = $this->reportRequest($user, ['include_details' => 'yes']);

        $response->assertUnprocessable();
        $response->assertJsonValidationErrors('include_details');
    }

    public function test_service_computes_totals_per_currency_and_excludes_cancelled_and_out_of_range_operations(): void
    {
        $user = $this->createUserWithRole('tresorier');

        $usd = $this->seededCurrency('USD');
        $cdf = $this->seededCurrency('CDF');
        $tithe = $this->contributionCategory('tithe');
        $offering = $this->contributionCategory('ordinary_offering');
        $operations = $this->expenseCategory('operations');
        $transport = $this->expenseCategory('transport');

        $this->createContribution($user, [
            'currency_id' => $usd->id,
            'category_id' => $tithe->id,
            'amount' => '100.50',
            'contributed_at' => CarbonImmutable::parse('2026-11-15 10:00:00', 'UTC'),
        ]);
        $this->createContribution($user, [
            'currency_id' => $usd->id,
            'category_id' => $offering->id,
            'amount' => '200.25',
            'contributed_at' => CarbonImmutable::parse('2026-11-20 10:00:00', 'UTC'),
        ]);
        Contribution::factory()->cancelled()->create([
            'currency_id' => $usd->id,
            'category_id' => $tithe->id,
            'amount' => '999.00',
            'contributed_at' => CarbonImmutable::parse('2026-11-21 10:00:00', 'UTC'),
            'recorded_by' => $user->id,
            'member_id' => null,
            'event_id' => null,
        ]);
        $this->createContribution($user, [
            'currency_id' => $usd->id,
            'category_id' => $tithe->id,
            'amount' => '50.00',
            'contributed_at' => CarbonImmutable::parse('2026-12-01 00:00:00', 'UTC'),
        ]);
        $this->createContribution($user, [
            'currency_id' => $cdf->id,
            'category_id' => $tithe->id,
            'amount' => '1000.00',
            'contributed_at' => CarbonImmutable::parse('2026-11-10 09:00:00', 'UTC'),
        ]);

        $this->createExpense($user, [
            'currency_id' => $usd->id,
            'category_id' => $operations->id,
            'amount' => '80.10',
            'spent_at' => CarbonImmutable::parse('2026-11-12 12:00:00', 'UTC'),
        ]);
        Expense::factory()->cancelled()->create([
            'currency_id' => $usd->id,
            'category_id' => $operations->id,
            'amount' => '500.00',
            'spent_at' => CarbonImmutable::parse('2026-11-13 12:00:00', 'UTC'),
            'recorded_by' => $user->id,
            'event_id' => null,
        ]);
        $this->createExpense($user, [
            'currency_id' => $usd->id,
            'category_id' => $transport->id,
            'amount' => '20.00',
            'spent_at' => CarbonImmutable::parse('2026-10-31 23:59:59', 'UTC'),
        ]);
        $this->createExpense($user, [
            'currency_id' => $cdf->id,
            'category_id' => $operations->id,
            'amount' => '400.00',
            'spent_at' => CarbonImmutable::parse('2026-11-18 12:00:00', 'UTC'),
        ]);

        $report = app(FinancialReportService::class)->build(
            $user,
            ReportPeriod::fromValidated(['start_date' => self::START_DATE, 'end_date' => self::END_DATE]),
            null,
            false,
        );

        $sections = collect($report['currencies'])->keyBy('currency.code');

        $this->assertSame(['CDF', 'USD'], $sections->keys()->all());
        $this->assertTrue($report['has_data']);

        $this->assertSame('1000.00', $sections['CDF']['contributions']['total']);
        $this->assertSame(1, $sections['CDF']['contributions']['count']);
        $this->assertSame('400.00', $sections['CDF']['expenses']['total']);
        $this->assertSame('600.00', $sections['CDF']['balance']);

        $this->assertSame('300.75', $sections['USD']['contributions']['total']);
        $this->assertSame(2, $sections['USD']['contributions']['count']);
        $this->assertSame(['Dîme', 'Offrande ordinaire'], array_column($sections['USD']['contributions']['by_category'], 'name'));
        $this->assertSame('100.50', $sections['USD']['contributions']['by_category'][0]['total']);
        $this->assertSame('200.25', $sections['USD']['contributions']['by_category'][1]['total']);
        $this->assertSame('80.10', $sections['USD']['expenses']['total']);
        $this->assertSame(1, $sections['USD']['expenses']['count']);
        $this->assertSame('220.65', $sections['USD']['balance']);
        $this->assertArrayNotHasKey('details', $sections['USD']);
    }

    public function test_service_includes_period_boundaries_and_filters_by_currency(): void
    {
        $user = $this->createUserWithRole('tresorier');

        $usd = $this->seededCurrency('USD');
        $cdf = $this->seededCurrency('CDF');
        $tithe = $this->contributionCategory('tithe');

        $this->createContribution($user, [
            'currency_id' => $usd->id,
            'category_id' => $tithe->id,
            'amount' => '10.00',
            'contributed_at' => CarbonImmutable::parse('2026-11-01 00:00:00', 'UTC'),
        ]);
        $this->createContribution($user, [
            'currency_id' => $usd->id,
            'category_id' => $tithe->id,
            'amount' => '20.00',
            'contributed_at' => CarbonImmutable::parse('2026-11-30 23:59:59', 'UTC'),
        ]);
        $this->createContribution($user, [
            'currency_id' => $usd->id,
            'category_id' => $tithe->id,
            'amount' => '40.00',
            'contributed_at' => CarbonImmutable::parse('2026-10-31 23:59:59', 'UTC'),
        ]);
        $this->createContribution($user, [
            'currency_id' => $usd->id,
            'category_id' => $tithe->id,
            'amount' => '80.00',
            'contributed_at' => CarbonImmutable::parse('2026-12-01 00:00:00', 'UTC'),
        ]);
        $this->createContribution($user, [
            'currency_id' => $cdf->id,
            'category_id' => $tithe->id,
            'amount' => '50.00',
            'contributed_at' => CarbonImmutable::parse('2026-11-15 10:00:00', 'UTC'),
        ]);

        $period = ReportPeriod::fromValidated([
            'start_date' => self::START_DATE,
            'end_date' => self::END_DATE,
        ]);

        $allCurrencies = app(FinancialReportService::class)->build($user, $period, null, false);
        $sections = collect($allCurrencies['currencies'])->keyBy('currency.code');

        $this->assertSame('30.00', $sections['USD']['contributions']['total']);
        $this->assertSame(2, $sections['USD']['contributions']['count']);
        $this->assertSame('50.00', $sections['CDF']['contributions']['total']);

        $singleCurrency = app(FinancialReportService::class)->build($user, $period, 'USD', false);
        $singleSections = collect($singleCurrency['currencies'])->keyBy('currency.code');

        $this->assertSame(['USD'], $singleSections->keys()->all());
        $this->assertSame('30.00', $singleSections['USD']['contributions']['total']);
    }

    public function test_service_returns_exact_zero_totals_for_a_period_without_data(): void
    {
        $user = $this->createUserWithRole('tresorier');

        $report = app(FinancialReportService::class)->build(
            $user,
            ReportPeriod::fromValidated(['start_date' => '2025-01-01', 'end_date' => '2025-01-31']),
            null,
            true,
        );

        $this->assertFalse($report['has_data']);
        $this->assertNotEmpty($report['currencies']);

        foreach ($report['currencies'] as $section) {
            $this->assertFalse($section['has_data']);
            $this->assertSame('0.00', $section['contributions']['total']);
            $this->assertSame(0, $section['contributions']['count']);
            $this->assertSame('0.00', $section['expenses']['total']);
            $this->assertSame(0, $section['expenses']['count']);
            $this->assertSame('0.00', $section['balance']);
            $this->assertSame([], $section['contributions']['by_category']);
            $this->assertSame([], $section['details']['contributions']);
            $this->assertSame([], $section['details']['expenses']);
        }
    }

    public function test_service_builds_operation_details_without_cancelled_transactions(): void
    {
        $user = $this->createUserWithRole('tresorier');

        $usd = $this->seededCurrency('USD');
        $tithe = $this->contributionCategory('tithe');
        $operations = $this->expenseCategory('operations');
        $member = Member::factory()->create([
            'first_name' => 'Jean',
            'last_name' => 'Kabasele',
            'post_name' => 'Mukendi',
        ]);

        $this->createContribution($user, [
            'member_id' => $member->id,
            'currency_id' => $usd->id,
            'category_id' => $tithe->id,
            'amount' => '75.00',
            'contributed_at' => CarbonImmutable::parse('2026-11-05 10:00:00', 'UTC'),
        ]);
        Contribution::factory()->cancelled()->create([
            'currency_id' => $usd->id,
            'category_id' => $tithe->id,
            'amount' => '999.00',
            'contributed_at' => CarbonImmutable::parse('2026-11-06 10:00:00', 'UTC'),
            'recorded_by' => $user->id,
            'member_id' => null,
            'event_id' => null,
        ]);
        $this->createExpense($user, [
            'currency_id' => $usd->id,
            'category_id' => $operations->id,
            'label' => 'Facture eau',
            'amount' => '30.00',
            'spent_at' => CarbonImmutable::parse('2026-11-07 10:00:00', 'UTC'),
        ]);

        $report = app(FinancialReportService::class)->build(
            $user,
            ReportPeriod::fromValidated(['start_date' => self::START_DATE, 'end_date' => self::END_DATE]),
            'USD',
            true,
        );

        $section = $report['currencies'][0];

        $this->assertTrue($report['include_details']);
        $this->assertCount(1, $section['details']['contributions']);
        $this->assertCount(1, $section['details']['expenses']);
        $this->assertSame('Kabasele Mukendi Jean', $section['details']['contributions'][0]['designation']);
        $this->assertSame('75.00', $section['details']['contributions'][0]['amount']);
        $this->assertSame('Facture eau', $section['details']['expenses'][0]['designation']);
        $this->assertSame('30.00', $section['details']['expenses'][0]['amount']);
    }
}
