<?php

namespace Database\Factories;

use App\Models\Currency;
use App\Models\ParishSetting;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<ParishSetting>
 */
class ParishSettingFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'parish_name' => fake()->company(),
            'logo_path' => null,
            'address' => fake()->address(),
            'phone' => fake()->numerify('+243#########'),
            'email' => fake()->safeEmail(),
            'timezone' => 'UTC',
            'default_currency_id' => Currency::factory(),
        ];
    }
}
