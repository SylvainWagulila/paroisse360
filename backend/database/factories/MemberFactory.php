<?php

namespace Database\Factories;

use App\Models\Member;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Member>
 */
class MemberFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'member_number' => fake()->unique()->numerify('MEM-######'),
            'last_name' => fake()->lastName(),
            'post_name' => fake()->optional()->lastName(),
            'first_name' => fake()->firstName(),
            'phone' => fake()->optional()->numerify('+243#########'),
            'email' => fake()->optional()->safeEmail(),
            'gender' => fake()->randomElement(['male', 'female']),
            'birth_date' => fake()->dateTimeBetween('-80 years', '-18 years'),
            'address' => fake()->city(),
            'registration_date' => fake()->dateTimeBetween('-5 years', 'now'),
            'notes' => fake()->optional()->sentence(),
            'status' => Member::STATUS_ACTIVE,
            'archived_at' => null,
            'archived_by' => null,
        ];
    }

    public function archived(): static
    {
        return $this->state(fn (array $attributes) => [
            'status' => Member::STATUS_ARCHIVED,
            'archived_at' => now(),
            'archived_by' => User::factory(),
        ]);
    }
}
