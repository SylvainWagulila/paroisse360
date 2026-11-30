<?php

namespace Database\Factories;

use App\Models\Currency;
use App\Models\Event;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Carbon;

/**
 * @extends Factory<Event>
 */
class EventFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'title' => ucfirst(fake()->words(4, true)),
            'description' => fake()->optional()->paragraph(),
            'type' => fake()->randomElement(['worship', 'meeting', 'charity', 'youth', 'other']),
            'starts_at' => fake()->dateTimeBetween('-1 month', '+3 months'),
            'ends_at' => fn (array $attributes) => Carbon::parse($attributes['starts_at'])->addHours(2),
            'location' => fake()->optional()->city(),
            'manager_id' => User::factory(),
            'status' => Event::STATUS_PLANNED,
            'collection_target' => null,
            'target_currency_id' => null,
        ];
    }

    public function upcoming(): static
    {
        return $this->state(fn (array $attributes) => [
            'starts_at' => fake()->dateTimeBetween('+1 day', '+3 months'),
            'ends_at' => null,
            'status' => Event::STATUS_PLANNED,
        ]);
    }

    public function past(): static
    {
        return $this->state(fn (array $attributes) => [
            'starts_at' => fake()->dateTimeBetween('-6 months', '-1 day'),
            'ends_at' => null,
            'status' => Event::STATUS_FINISHED,
        ]);
    }

    public function cancelled(): static
    {
        return $this->state(fn (array $attributes) => [
            'status' => Event::STATUS_CANCELLED,
        ]);
    }

    public function withCollectionTarget(): static
    {
        return $this->state(fn (array $attributes) => [
            'collection_target' => number_format(fake()->randomFloat(2, 100, 5000), 2, '.', ''),
            'target_currency_id' => Currency::factory(),
        ]);
    }
}
