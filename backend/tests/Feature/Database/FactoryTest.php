<?php

namespace Tests\Feature\Database;

use App\Models\ActivityLog;
use App\Models\Contribution;
use App\Models\ContributionCategory;
use App\Models\Currency;
use App\Models\Event;
use App\Models\Expense;
use App\Models\ExpenseCategory;
use App\Models\Member;
use App\Models\MemberGroup;
use App\Models\ParishSetting;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class FactoryTest extends TestCase
{
    use RefreshDatabase;

    public function test_all_factories_create_valid_related_data(): void
    {
        $user = User::factory()->create();
        $currency = Currency::factory()->create();
        $setting = ParishSetting::factory()->create();
        $member = Member::factory()->create();
        $archivedMember = Member::factory()->archived()->create();
        $group = MemberGroup::factory()->create();
        $event = Event::factory()->withCollectionTarget()->create();
        $contributionCategory = ContributionCategory::factory()->create();
        $expenseCategory = ExpenseCategory::factory()->create();
        $contribution = Contribution::factory()->create(['member_id' => $member->id]);
        $expense = Expense::factory()->create();
        $log = ActivityLog::factory()->create();

        $this->assertTrue($user->exists);
        $this->assertTrue($currency->exists);
        $this->assertTrue($setting->exists);
        $this->assertNotNull($setting->defaultCurrency);
        $this->assertTrue($member->exists);
        $this->assertSame(Member::STATUS_ARCHIVED, $archivedMember->status);
        $this->assertNotNull($archivedMember->archived_at);
        $this->assertNotNull($archivedMember->archivedBy);
        $this->assertTrue($group->exists);
        $this->assertNotNull($event->targetCurrency);
        $this->assertSame('decimal:2', $event->getCasts()['collection_target']);
        $this->assertTrue($contributionCategory->exists);
        $this->assertTrue($expenseCategory->exists);
        $this->assertNotNull($contribution->member);
        $this->assertNotNull($contribution->category);
        $this->assertNotNull($contribution->currency);
        $this->assertNotNull($contribution->recordedBy);
        $this->assertNotNull($expense->category);
        $this->assertNotNull($expense->currency);
        $this->assertNotNull($expense->recordedBy);
        $this->assertIsArray($log->after);
        $this->assertIsArray($log->metadata);
    }

    public function test_contribution_factory_supports_anonymous_and_cancelled_states(): void
    {
        $anonymous = Contribution::factory()->anonymous()->create();
        $cancelled = Contribution::factory()->cancelled()->create();

        $this->assertNull($anonymous->member_id);
        $this->assertSame(Contribution::STATUS_CANCELLED, $cancelled->status);
        $this->assertNotNull($cancelled->cancelled_at);
        $this->assertNotNull($cancelled->cancelled_by);
        $this->assertNotNull($cancelled->cancellation_reason);
    }

    public function test_event_factory_supports_upcoming_and_past_states(): void
    {
        $upcoming = Event::factory()->upcoming()->create();
        $past = Event::factory()->past()->create();

        $this->assertTrue($upcoming->starts_at->isFuture());
        $this->assertTrue($past->starts_at->isPast());
        $this->assertSame(Event::STATUS_FINISHED, $past->status);
    }
}
