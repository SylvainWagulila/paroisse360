<?php

namespace Database\Factories;

use App\Models\Currency;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Currency>
 */
class CurrencyFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'code' => fake()->unique()->randomElement([
                'EUR', 'GBP', 'CAD', 'JPY', 'CHF', 'AUD', 'NGN', 'ZAR', 'KES', 'GHS',
                'XAF', 'XOF', 'CNY', 'INR', 'BRL', 'MXN', 'SEK', 'NOK', 'DKK', 'PLN',
            ]),
            'name' => fake()->words(2, true),
            'symbol' => fake()->randomElement(['$', 'FC', '€', null]),
            'decimal_places' => 2,
            'is_active' => true,
        ];
    }

    public function inactive(): static
    {
        return $this->state(fn (array $attributes) => [
            'is_active' => false,
        ]);
    }
}
