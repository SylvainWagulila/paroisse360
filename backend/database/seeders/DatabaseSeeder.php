<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    /**
     * Seed the reference data required by the application.
     *
     * Demonstration data lives in DemoDataSeeder and is never executed here.
     */
    public function run(): void
    {
        $this->call([
            RolesAndPermissionsSeeder::class,
            CurrencySeeder::class,
            ContributionCategorySeeder::class,
            ExpenseCategorySeeder::class,
            ParishSettingSeeder::class,
        ]);
    }
}
