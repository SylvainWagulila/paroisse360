<?php

namespace Database\Seeders;

use App\Models\Currency;
use Illuminate\Database\Seeder;

class CurrencySeeder extends Seeder
{
    /**
     * Currencies proposed by the reference documents (to be confirmed).
     */
    public function run(): void
    {
        $currencies = [
            [
                'code' => 'USD',
                'name' => 'Dollar américain',
                'symbol' => '$',
                'decimal_places' => 2,
                'is_active' => true,
            ],
            [
                'code' => 'CDF',
                'name' => 'Franc congolais',
                'symbol' => 'FC',
                'decimal_places' => 2,
                'is_active' => true,
            ],
        ];

        foreach ($currencies as $currency) {
            Currency::updateOrCreate(
                ['code' => $currency['code']],
                $currency,
            );
        }
    }
}
