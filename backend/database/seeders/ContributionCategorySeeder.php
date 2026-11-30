<?php

namespace Database\Seeders;

use App\Models\ContributionCategory;
use Illuminate\Database\Seeder;

class ContributionCategorySeeder extends Seeder
{
    public function run(): void
    {
        $categories = [
            ['name' => 'Dîme', 'slug' => 'tithe', 'sort_order' => 1],
            ['name' => 'Offrande ordinaire', 'slug' => 'ordinary_offering', 'sort_order' => 2],
            ['name' => 'Offrande spéciale', 'slug' => 'special_offering', 'sort_order' => 3],
            ['name' => 'Don', 'slug' => 'donation', 'sort_order' => 4],
            ['name' => 'Contribution événement', 'slug' => 'event_contribution', 'sort_order' => 5],
            ['name' => 'Autre', 'slug' => 'other', 'sort_order' => 6],
        ];

        foreach ($categories as $category) {
            ContributionCategory::updateOrCreate(
                ['slug' => $category['slug']],
                $category + ['is_active' => true],
            );
        }
    }
}
