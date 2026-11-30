<?php

namespace Database\Factories;

use App\Models\Currency;
use App\Models\Event;
use App\Models\Expense;
use App\Models\ExpenseCategory;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Expense>
 */
class ExpenseFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'reference' => 'EXP-'.now()->format('Ym').'-'.fake()->unique()->numerify('######'),
            'label' => ucfirst(fake()->words(3, true)),
            'category_id' => ExpenseCategory::factory(),
            'event_id' => fake()->boolean(30) ? Event::factory() : null,
            'currency_id' => Currency::factory(),
            'amount' => number_format(fake()->randomFloat(2, 1, 5000), 2, '.', ''),
            'spent_at' => fake()->dateTimeBetween('-6 months', 'now'),
            'payment_method' => fake()->randomElement([
                Expense::PAYMENT_CASH,
                Expense::PAYMENT_MOBILE_MONEY,
                Expense::PAYMENT_BANK_TRANSFER,
                Expense::PAYMENT_OTHER,
            ]),
            'description' => fake()->optional()->sentence(),
            'receipt_path' => null,
            'recorded_by' => User::factory(),
            'status' => Expense::STATUS_ACTIVE,
            'cancelled_at' => null,
            'cancelled_by' => null,
            'cancellation_reason' => null,
        ];
    }

    public function cancelled(): static
    {
        return $this->state(fn (array $attributes) => [
            'status' => Expense::STATUS_CANCELLED,
            'cancelled_at' => now(),
            'cancelled_by' => User::factory(),
            'cancellation_reason' => 'Annulation de test.',
        ]);
    }
}
