<?php

namespace Database\Seeders;

use App\Models\Currency;
use App\Models\ParishSetting;
use Illuminate\Database\Seeder;

class ParishSettingSeeder extends Seeder
{
    /**
     * Create a single placeholder row. Real parish identity remains to be confirmed.
     */
    public function run(): void
    {
        if (ParishSetting::query()->exists()) {
            return;
        }

        ParishSetting::create([
            'parish_name' => 'Paroisse360',
            'logo_path' => null,
            'address' => null,
            'phone' => null,
            'email' => null,
            'timezone' => null,
            'default_currency_id' => Currency::query()->where('code', 'USD')->value('id'),
        ]);
    }
}
