<?php

namespace Database\Factories;

use App\Models\Contribution;
use App\Models\ContributionCategory;
use App\Models\Currency;
use App\Models\Event;
use App\Models\Member;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Contribution>
 */
class ContributionFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'reference' => 'CON-'.now()->format('Ym').'-'.fake()->unique()->numerify('######'),
            'member_id' => fake()->boolean(70) ? Member::factory() : null,
            'category_id' => ContributionCategory::factory(),
            'event_id' => fake()->boolean(30) ? Event::factory() : null,
            'currency_id' => Currency::factory(),
            'amount' => number_format(fake()->randomFloat(2, 1, 5000), 2, '.', ''),
            'contributed_at' => fake()->dateTimeBetween('-6 months', 'now'),
            'payment_method' => fake()->randomElement([
                Contribution::PAYMENT_CASH,
                Contribution::PAYMENT_MOBILE_MONEY,
                Contribution::PAYMENT_BANK_TRANSFER,
                Contribution::PAYMENT_OTHER,
            ]),
            'notes' => fake()->optional()->sentence(),
            'recorded_by' => User::factory(),
            'status' => Contribution::STATUS_ACTIVE,
            'cancelled_at' => null,
            'cancelled_by' => null,
            'cancellation_reason' => null,
        ];
    }

    public function anonymous(): static
    {
        return $this->state(fn (array $attributes) => [
            'member_id' => null,
        ]);
    }

    public function cancelled(): static
    {
        return $this->state(fn (array $attributes) => [
            'status' => Contribution::STATUS_CANCELLED,
            'cancelled_at' => now(),
            'cancelled_by' => User::factory(),
            'cancellation_reason' => 'Annulation de test.',
        ]);
    }
}
