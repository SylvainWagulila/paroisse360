<?php

namespace Tests\Feature\Database;

use App\Models\Contribution;
use App\Models\ContributionCategory;
use App\Models\Currency;
use App\Models\Event;
use App\Models\Expense;
use App\Models\ExpenseCategory;
use App\Models\Member;
use App\Models\ParishSetting;
use App\Models\User;
use Database\Seeders\DemoDataSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Spatie\Permission\Models\Permission;
use Spatie\Permission\Models\Role;
use Tests\TestCase;

class SeederTest extends TestCase
{
    use RefreshDatabase;

    public function test_reference_seeders_create_expected_data(): void
    {
        $this->seed();

        $this->assertSame(4, Role::query()->count());
        $this->assertSame(27, Permission::query()->count());
        $this->assertSame(2, Currency::query()->count());
        $this->assertSame(6, ContributionCategory::query()->count());
        $this->assertSame(7, ExpenseCategory::query()->count());
        $this->assertSame(1, ParishSetting::query()->count());

        $this->assertDatabaseHas('currencies', ['code' => 'USD', 'is_active' => true]);
        $this->assertDatabaseHas('currencies', ['code' => 'CDF', 'is_active' => true]);
        $this->assertDatabaseHas('contribution_categories', ['slug' => 'tithe', 'is_active' => true]);
        $this->assertDatabaseHas('expense_categories', ['slug' => 'operations', 'is_active' => true]);
    }

    public function test_roles_receive_their_initial_permission_matrix(): void
    {
        $this->seed();

        $admin = Role::findByName('admin_paroisse', 'web');
        $treasurer = Role::findByName('tresorier', 'web');
        $secretary = Role::findByName('secretaire', 'web');
        $activities = Role::findByName('responsable_activites', 'web');

        $this->assertSame(27, $admin->permissions()->count());
        $this->assertSame(13, $treasurer->permissions()->count());
        $this->assertSame(10, $secretary->permissions()->count());
        $this->assertSame(8, $activities->permissions()->count());

        $this->assertTrue($treasurer->hasPermissionTo('reports.financial.export'));
        $this->assertFalse($treasurer->hasPermissionTo('users.create'));
        $this->assertTrue($secretary->hasPermissionTo('members.archive'));
        $this->assertFalse($secretary->hasPermissionTo('contributions.create'));
    }

    public function test_seeders_are_idempotent(): void
    {
        $this->seed();
        $this->seed();

        $this->assertSame(4, Role::query()->count());
        $this->assertSame(27, Permission::query()->count());
        $this->assertSame(2, Currency::query()->count());
        $this->assertSame(6, ContributionCategory::query()->count());
        $this->assertSame(7, ExpenseCategory::query()->count());
        $this->assertSame(1, ParishSetting::query()->count());

        $this->assertSame(1, Currency::query()->where('code', 'USD')->count());
        $this->assertSame(1, ContributionCategory::query()->where('slug', 'tithe')->count());
        $this->assertSame(1, ExpenseCategory::query()->where('slug', 'other')->count());
    }

    public function test_demo_data_seeder_is_idempotent(): void
    {
        $this->seed(DemoDataSeeder::class);

        $counts = [
            'users' => User::query()->count(),
            'members' => Member::query()->count(),
            'events' => Event::query()->count(),
            'contributions' => Contribution::query()->count(),
            'expenses' => Expense::query()->count(),
        ];

        $this->assertSame(10, $counts['contributions']);
        $this->assertSame(7, $counts['expenses']);

        $this->seed(DemoDataSeeder::class);

        $this->assertSame($counts['users'], User::query()->count());
        $this->assertSame($counts['members'], Member::query()->count());
        $this->assertSame($counts['events'], Event::query()->count());
        $this->assertSame($counts['contributions'], Contribution::query()->count());
        $this->assertSame($counts['expenses'], Expense::query()->count());
    }
}
