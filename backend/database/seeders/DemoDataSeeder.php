<?php

namespace Database\Seeders;

use App\Models\Contribution;
use App\Models\ContributionCategory;
use App\Models\Currency;
use App\Models\Event;
use App\Models\Expense;
use App\Models\ExpenseCategory;
use App\Models\Member;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

class DemoDataSeeder extends Seeder
{
    /**
     * Development/demonstration data. Never run by DatabaseSeeder.
     *
     * Demo accounts are local-only. A password can be provided through
     * DEMO_SEED_PASSWORD; otherwise a random password is generated and printed.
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

        $configuredPassword = env('DEMO_SEED_PASSWORD');
        $password = $configuredPassword ?: Str::password(20);
        $createdAccount = false;

        $accounts = [
            ['email' => 'demo.admin@paroisse360.test', 'name' => 'Administrateur démo', 'role' => 'admin_paroisse'],
            ['email' => 'demo.tresorier@paroisse360.test', 'name' => 'Trésorier démo', 'role' => 'tresorier'],
            ['email' => 'demo.secretaire@paroisse360.test', 'name' => 'Secrétaire démo', 'role' => 'secretaire'],
            ['email' => 'demo.activites@paroisse360.test', 'name' => 'Responsable activités démo', 'role' => 'responsable_activites'],
        ];

        $users = [];

        foreach ($accounts as $account) {
            $user = User::firstOrCreate(
                ['email' => $account['email']],
                [
                    'name' => $account['name'],
                    'username' => null,
                    'phone' => null,
                    'password' => $password,
                    'is_active' => true,
                ],
            );

            $createdAccount = $createdAccount || $user->wasRecentlyCreated;

            $user->syncRoles([$account['role']]);
            $users[$account['role']] = $user;
        }

        if ($createdAccount && ! $configuredPassword) {
            $this->command?->warn('Mot de passe généré pour les comptes de démonstration : '.$password);
        }

        if (Member::query()->where('email', 'demo.membre@paroisse360.test')->exists()) {
            $this->command?->info('Données de démonstration déjà présentes, aucune duplication.');

            return;
        }

        $members = Member::factory()->count(10)->create();
        $members->push(Member::factory()->create(['email' => 'demo.membre@paroisse360.test']));
        $members->push(Member::factory()->archived()->create());

        $usd = Currency::query()->where('code', 'USD')->firstOrFail();
        $cdf = Currency::query()->where('code', 'CDF')->firstOrFail();
        $tithe = ContributionCategory::query()->where('slug', 'tithe')->firstOrFail();
        $offering = ContributionCategory::query()->where('slug', 'ordinary_offering')->firstOrFail();
        $operations = ExpenseCategory::query()->where('slug', 'operations')->firstOrFail();
        $utilities = ExpenseCategory::query()->where('slug', 'utilities')->firstOrFail();

        $event = Event::factory()->upcoming()->create([
            'manager_id' => $users['responsable_activites']->id,
            'target_currency_id' => $usd->id,
            'collection_target' => '1500.00',
        ]);

        foreach ($members->take(8) as $index => $member) {
            Contribution::factory()->create([
                'member_id' => $member->id,
                'category_id' => $index % 2 === 0 ? $tithe->id : $offering->id,
                'event_id' => $index % 3 === 0 ? $event->id : null,
                'currency_id' => $index % 2 === 0 ? $usd->id : $cdf->id,
                'recorded_by' => $users['tresorier']->id,
            ]);
        }

        Contribution::factory()->anonymous()->create([
            'category_id' => $offering->id,
            'event_id' => $event->id,
            'currency_id' => $usd->id,
            'recorded_by' => $users['tresorier']->id,
        ]);

        Contribution::factory()->cancelled()->create([
            'category_id' => $tithe->id,
            'currency_id' => $usd->id,
            'recorded_by' => $users['tresorier']->id,
            'cancelled_by' => $users['admin_paroisse']->id,
        ]);

        Expense::factory()->count(5)->create([
            'category_id' => $operations->id,
            'currency_id' => $usd->id,
            'recorded_by' => $users['tresorier']->id,
        ]);

        Expense::factory()->create([
            'category_id' => $utilities->id,
            'event_id' => $event->id,
            'currency_id' => $cdf->id,
            'recorded_by' => $users['tresorier']->id,
        ]);

        Expense::factory()->cancelled()->create([
            'category_id' => $operations->id,
            'currency_id' => $usd->id,
            'recorded_by' => $users['tresorier']->id,
            'cancelled_by' => $users['admin_paroisse']->id,
        ]);

        $this->command?->info('Données de démonstration créées.');
    }
}
