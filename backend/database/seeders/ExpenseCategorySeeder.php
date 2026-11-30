<?php

namespace Database\Seeders;

use App\Models\ExpenseCategory;
use Illuminate\Database\Seeder;

class ExpenseCategorySeeder extends Seeder
{
    public function run(): void
    {
        $categories = [
            ['name' => 'Fonctionnement', 'slug' => 'operations', 'sort_order' => 1],
            ['name' => 'Eau et électricité', 'slug' => 'utilities', 'sort_order' => 2],
            ['name' => 'Entretien', 'slug' => 'maintenance', 'sort_order' => 3],
            ['name' => 'Activités et événements', 'slug' => 'events', 'sort_order' => 4],
            ['name' => 'Transport', 'slug' => 'transport', 'sort_order' => 5],
            ['name' => 'Matériel', 'slug' => 'equipment', 'sort_order' => 6],
            ['name' => 'Autre', 'slug' => 'other', 'sort_order' => 7],
        ];

        foreach ($categories as $category) {
            ExpenseCategory::updateOrCreate(
                ['slug' => $category['slug']],
                $category + ['is_active' => true],
            );
        }
    }
}
