<?php

namespace Tests\Feature\Database;

use App\Models\Contribution;
use App\Models\Currency;
use App\Models\Expense;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class FinancialIntegrityTest extends TestCase
{
    use RefreshDatabase;

    public function test_amounts_are_cast_to_two_decimal_strings(): void
    {
        $contribution = Contribution::factory()->create(['amount' => '125.50']);
        $expense = Expense::factory()->create(['amount' => '75.25']);

        $this->assertSame('125.50', $contribution->amount);
        $this->assertSame('75.25', $expense->amount);
    }

    public function test_cancelled_transactions_are_excluded_from_active_scopes(): void
    {
        $activeContribution = Contribution::factory()->create();
        $cancelledContribution = Contribution::factory()->cancelled()->create();
        $activeExpense = Expense::factory()->create();
        $cancelledExpense = Expense::factory()->cancelled()->create();

        $this->assertTrue(Contribution::active()->pluck('id')->contains($activeContribution->id));
        $this->assertFalse(Contribution::active()->pluck('id')->contains($cancelledContribution->id));
        $this->assertTrue(Expense::active()->pluck('id')->contains($activeExpense->id));
        $this->assertFalse(Expense::active()->pluck('id')->contains($cancelledExpense->id));
    }

    public function test_currencies_are_not_mixed_in_aggregates(): void
    {
        $usd = Currency::factory()->create(['code' => 'USD']);
        $cdf = Currency::factory()->create(['code' => 'CDF']);

        Contribution::factory()->create(['currency_id' => $usd->id, 'amount' => '100.00']);
        Contribution::factory()->create(['currency_id' => $usd->id, 'amount' => '50.50']);
        Contribution::factory()->create(['currency_id' => $cdf->id, 'amount' => '250000.00']);
        Contribution::factory()->cancelled()->create(['currency_id' => $usd->id, 'amount' => '999.99']);

        $usdTotal = (string) Contribution::active()->where('currency_id', $usd->id)->sum('amount');
        $cdfTotal = (string) Contribution::active()->where('currency_id', $cdf->id)->sum('amount');

        $this->assertSame('150.5', $usdTotal);
        $this->assertSame('250000', $cdfTotal);
    }

    public function test_financial_references_are_unique(): void
    {
        $contribution = Contribution::factory()->create();

        $this->expectException(QueryException::class);

        Contribution::factory()->create(['reference' => $contribution->reference]);
    }

    public function test_referenced_currency_cannot_be_deleted(): void
    {
        $currency = Currency::factory()->create();
        Contribution::factory()->create(['currency_id' => $currency->id]);

        $this->expectException(QueryException::class);

        $currency->delete();
    }

    public function test_anonymous_contribution_is_allowed(): void
    {
        $contribution = Contribution::factory()->anonymous()->create();

        $this->assertNull($contribution->member_id);
        $this->assertDatabaseHas('contributions', [
            'id' => $contribution->id,
            'member_id' => null,
        ]);
    }
}
