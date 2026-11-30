<?php

namespace Database\Factories;

use App\Models\ContributionCategory;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<ContributionCategory>
 */
class ContributionCategoryFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'name' => ucfirst(fake()->unique()->words(2, true)),
            'slug' => fake()->unique()->slug(2),
            'description' => fake()->optional()->sentence(),
            'is_active' => true,
            'sort_order' => fake()->numberBetween(0, 20),
        ];
    }
}
