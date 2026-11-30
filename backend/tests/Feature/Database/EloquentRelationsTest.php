<?php

namespace Tests\Feature\Database;

use App\Models\Contribution;
use App\Models\ContributionCategory;
use App\Models\Currency;
use App\Models\Event;
use App\Models\Expense;
use App\Models\ExpenseCategory;
use App\Models\Member;
use App\Models\MemberGroup;
use App\Models\User;
use Database\Seeders\RolesAndPermissionsSeeder;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class EloquentRelationsTest extends TestCase
{
    use RefreshDatabase;

    public function test_member_relations_and_group_pivot(): void
    {
        $user = User::factory()->create();
        $member = Member::factory()->create([
            'archived_by' => $user->id,
            'status' => Member::STATUS_ARCHIVED,
            'archived_at' => now(),
        ]);

        $group = MemberGroup::factory()->create();
        $member->memberGroups()->attach($group);

        $member->refresh();

        $this->assertTrue($member->archivedBy->is($user));
        $this->assertTrue($member->memberGroups->first()->is($group));
        $this->assertTrue($group->members->first()->is($member));
        $this->assertSame(1, $member->memberGroups()->count());
    }

    public function test_event_relations(): void
    {
        $manager = User::factory()->create();
        $currency = Currency::factory()->create();

        $event = Event::factory()->create([
            'manager_id' => $manager->id,
            'target_currency_id' => $currency->id,
            'collection_target' => '2500.00',
        ]);

        $contribution = Contribution::factory()->create(['event_id' => $event->id]);
        $expense = Expense::factory()->create(['event_id' => $event->id]);

        $this->assertTrue($event->manager->is($manager));
        $this->assertTrue($event->targetCurrency->is($currency));
        $this->assertTrue($event->contributions->first()->is($contribution));
        $this->assertTrue($event->expenses->first()->is($expense));
        $this->assertSame('2500.00', $event->collection_target);
    }

    public function test_contribution_relations(): void
    {
        $member = Member::factory()->create();
        $category = ContributionCategory::factory()->create();
        $currency = Currency::factory()->create();
        $recorder = User::factory()->create();
        $canceller = User::factory()->create();

        $contribution = Contribution::factory()->create([
            'member_id' => $member->id,
            'category_id' => $category->id,
            'currency_id' => $currency->id,
            'recorded_by' => $recorder->id,
            'cancelled_by' => $canceller->id,
        ]);

        $this->assertTrue($contribution->member->is($member));
        $this->assertTrue($contribution->category->is($category));
        $this->assertTrue($contribution->currency->is($currency));
        $this->assertTrue($contribution->recordedBy->is($recorder));
        $this->assertTrue($contribution->cancelledBy->is($canceller));
        $this->assertTrue($member->contributions->first()->is($contribution));
        $this->assertTrue($category->contributions->first()->is($contribution));
        $this->assertTrue($currency->contributions->first()->is($contribution));
        $this->assertTrue($recorder->recordedContributions->first()->is($contribution));
        $this->assertTrue($canceller->cancelledContributions->first()->is($contribution));
    }

    public function test_expense_relations(): void
    {
        $category = ExpenseCategory::factory()->create();
        $currency = Currency::factory()->create();
        $recorder = User::factory()->create();

        $expense = Expense::factory()->create([
            'category_id' => $category->id,
            'currency_id' => $currency->id,
            'recorded_by' => $recorder->id,
        ]);

        $this->assertTrue($expense->category->is($category));
        $this->assertTrue($expense->currency->is($currency));
        $this->assertTrue($expense->recordedBy->is($recorder));
        $this->assertTrue($category->expenses->first()->is($expense));
        $this->assertTrue($currency->expenses->first()->is($expense));
        $this->assertTrue($recorder->recordedExpenses->first()->is($expense));
    }

    public function test_user_can_receive_roles_and_permissions(): void
    {
        $this->seed(RolesAndPermissionsSeeder::class);

        $user = User::factory()->create();
        $user->assignRole('tresorier');

        $this->assertTrue($user->hasRole('tresorier'));
        $this->assertTrue($user->hasPermissionTo('contributions.create'));
        $this->assertFalse($user->hasPermissionTo('users.create'));
    }

    public function test_group_pivot_rejects_duplicates(): void
    {
        $member = Member::factory()->create();
        $group = MemberGroup::factory()->create();

        $member->memberGroups()->attach($group);

        $this->expectException(QueryException::class);

        $member->memberGroups()->attach($group);
    }
}
