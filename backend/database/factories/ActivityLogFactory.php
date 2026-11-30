<?php

namespace Database\Factories;

use App\Models\ActivityLog;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<ActivityLog>
 */
class ActivityLogFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'action' => fake()->randomElement([
                'contribution.created',
                'contribution.cancelled',
                'expense.created',
                'expense.cancelled',
                'member.archived',
            ]),
            'subject_type' => null,
            'subject_id' => null,
            'before' => null,
            'after' => ['status' => 'active'],
            'metadata' => ['source' => 'factory'],
            'ip_address' => fake()->ipv4(),
        ];
    }
}
