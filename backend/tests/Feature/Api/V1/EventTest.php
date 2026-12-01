<?php

namespace Tests\Feature\Api\V1;

use App\Models\Contribution;
use App\Models\ContributionCategory;
use App\Models\Currency;
use App\Models\Event;
use App\Models\Expense;
use App\Models\ExpenseCategory;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Spatie\Permission\Models\Role;
use Tests\TestCase;

class EventTest extends TestCase
{
    use RefreshDatabase;

    private function createUserWithRole(string $role, bool $active = true): User
    {
        $this->seed();

        $user = User::factory()->create([
            'is_active' => $active,
        ]);
        $user->syncRoles([$role]);

        return $user;
    }

    public function test_authorized_user_can_list_events_with_pagination(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        Event::factory()->count(15)->create(['status' => Event::STATUS_PLANNED]);
        Event::factory()->count(3)->cancelled()->create();

        $response = $this->withToken($token)
            ->getJson('/api/v1/events?per_page=10&page=2');

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('meta.current_page', 2)
            ->assertJsonPath('meta.per_page', 10)
            ->assertJsonPath('meta.total', 18)
            ->assertJsonPath('meta.last_page', 2);

        $this->assertCount(8, $response->json('data'));
    }

    public function test_list_supports_search_filters_period_and_sorting(): void
    {
        $user = $this->createUserWithRole('responsable_activites');
        $token = $user->createToken('mobile')->plainTextToken;

        $manager = User::factory()->create(['name' => 'Responsable Principal']);
        $otherManager = User::factory()->create(['name' => 'Autre Responsable']);

        $matching = Event::factory()->create([
            'title' => 'Retraite spirituelle de l\'Avent',
            'location' => 'Chapelle Saint-Joseph',
            'type' => 'worship',
            'status' => Event::STATUS_PLANNED,
            'manager_id' => $manager->id,
            'starts_at' => '2026-12-15 09:00:00',
            'ends_at' => '2026-12-15 17:00:00',
        ]);

        Event::factory()->create([
            'title' => 'Réunion comité finance',
            'location' => 'Salle paroissiale',
            'type' => 'meeting',
            'status' => Event::STATUS_FINISHED,
            'manager_id' => $otherManager->id,
            'starts_at' => '2026-11-10 10:00:00',
            'ends_at' => '2026-11-10 12:00:00',
        ]);

        Event::factory()->cancelled()->create([
            'title' => 'Concert annulé',
            'location' => 'Cour paroissiale',
            'type' => 'charity',
            'manager_id' => $manager->id,
            'starts_at' => '2026-12-20 15:00:00',
            'ends_at' => '2026-12-20 18:00:00',
        ]);

        $this->withToken($token)
            ->getJson('/api/v1/events?search=Avent&status=planned&type=worship&manager_id='.$manager->id.'&start_date=2026-12-01&end_date=2026-12-15')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/events?search=Saint-Joseph')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/events?status=cancelled')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.title', 'Concert annulé');

        $sorted = $this->withToken($token)
            ->getJson('/api/v1/events?sort_by=starts_at&sort_order=asc')
            ->assertOk();

        $this->assertSame('Réunion comité finance', $sorted->json('data.0.title'));

        $this->withToken($token)
            ->getJson('/api/v1/events?end_date=2026-11-30')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.title', 'Réunion comité finance');
    }

    public function test_list_validates_query_parameters(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        $this->withToken($token)
            ->getJson('/api/v1/events?status=archived&per_page=500&start_date=2026-12-20&end_date=2026-12-10&sort_by=unknown')
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_ERROR')
            ->assertJsonValidationErrors(['status', 'per_page', 'end_date', 'sort_by']);
    }

    public function test_authorized_user_can_view_event_details_without_sensitive_data(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $manager = User::factory()->create(['name' => 'Abbé Paul']);
        $currency = Currency::query()->where('code', 'USD')->firstOrFail();

        $event = Event::factory()->create([
            'title' => 'Culte dominical',
            'manager_id' => $manager->id,
            'collection_target' => '1200.50',
            'target_currency_id' => $currency->id,
        ]);

        $response = $this->withToken($token)->getJson('/api/v1/events/'.$event->id);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.id', $event->id)
            ->assertJsonPath('data.title', 'Culte dominical')
            ->assertJsonPath('data.manager_id', $manager->id)
            ->assertJsonPath('data.manager.name', 'Abbé Paul')
            ->assertJsonPath('data.collection_target', '1200.50')
            ->assertJsonPath('data.target_currency_id', $currency->id)
            ->assertJsonPath('data.target_currency.code', 'USD')
            ->assertJsonMissingPath('data.manager.password')
            ->assertJsonMissingPath('data.manager.email');
    }

    public function test_non_existent_event_returns_not_found(): void
    {
        $user = $this->createUserWithRole('admin_paroisse');
        $token = $user->createToken('mobile')->plainTextToken;

        $this->withToken($token)
            ->getJson('/api/v1/events/999999')
            ->assertStatus(404)
            ->assertJsonPath('code', 'NOT_FOUND');

        $this->withToken($token)
            ->putJson('/api/v1/events/999999', ['title' => 'Maj'])
            ->assertStatus(404)
            ->assertJsonPath('code', 'NOT_FOUND');

        $this->withToken($token)
            ->postJson('/api/v1/events/999999/cancel', ['reason' => 'Annulation'])
            ->assertStatus(404)
            ->assertJsonPath('code', 'NOT_FOUND');
    }

    public function test_authorized_user_can_create_event_with_currency_code_or_id(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        $manager = User::factory()->create(['name' => 'Responsable Jeunes', 'is_active' => true]);

        $response = $this->withToken($token)->postJson('/api/v1/events', [
            'title' => 'Veillée de prière',
            'description' => 'Veillée paroissiale mensuelle.',
            'type' => 'worship',
            'starts_at' => '2026-12-24T19:00:00Z',
            'ends_at' => '2026-12-24T23:00:00Z',
            'location' => 'Église principale',
            'manager_id' => $manager->id,
            'collection_target' => '500.00',
            'currency_code' => 'usd',
        ]);

        $response->assertStatus(201)
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Événement créé avec succès.')
            ->assertJsonPath('data.title', 'Veillée de prière')
            ->assertJsonPath('data.status', Event::STATUS_PLANNED)
            ->assertJsonPath('data.collection_target', '500.00')
            ->assertJsonPath('data.target_currency.code', 'USD')
            ->assertJsonPath('data.manager.id', $manager->id);

        $eventId = $response->json('data.id');
        $usd = Currency::query()->where('code', 'USD')->firstOrFail();

        $this->assertDatabaseHas('events', [
            'id' => $eventId,
            'title' => 'Veillée de prière',
            'status' => Event::STATUS_PLANNED,
            'manager_id' => $manager->id,
            'target_currency_id' => $usd->id,
        ]);

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $user->id,
            'action' => 'event.created',
            'subject_type' => Event::class,
            'subject_id' => $eventId,
        ]);

        $cdf = Currency::query()->where('code', 'CDF')->firstOrFail();

        $secondResponse = $this->withToken($token)->postJson('/api/v1/events', [
            'title' => 'Collecte caritative',
            'starts_at' => '2026-12-28T09:00:00Z',
            'collection_target' => '250000.00',
            'target_currency_id' => $cdf->id,
        ]);

        $secondResponse->assertStatus(201)
            ->assertJsonPath('data.target_currency_id', $cdf->id)
            ->assertJsonPath('data.target_currency.code', 'CDF');

        $minimalResponse = $this->withToken($token)->postJson('/api/v1/events', [
            'title' => 'Annonce paroissiale',
            'starts_at' => '2026-12-30T08:00:00Z',
        ]);

        $minimalResponse->assertStatus(201)
            ->assertJsonPath('data.status', Event::STATUS_PLANNED)
            ->assertJsonPath('data.manager_id', null)
            ->assertJsonPath('data.collection_target', null)
            ->assertJsonPath('data.target_currency_id', null);
    }

    public function test_create_event_validates_dates_amounts_currencies_manager_and_status(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        $inactiveManager = User::factory()->inactive()->create();
        $inactiveCurrency = Currency::factory()->inactive()->create(['code' => 'EUR']);
        $usd = Currency::query()->where('code', 'USD')->firstOrFail();

        $this->withToken($token)->postJson('/api/v1/events', [
            'title' => '',
            'starts_at' => '2026-12-10T10:00:00Z',
            'ends_at' => '2026-12-10T09:00:00Z',
            'manager_id' => $inactiveManager->id,
            'status' => Event::STATUS_CANCELLED,
            'collection_target' => '0.00',
            'currency_code' => $inactiveCurrency->code,
        ])
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_ERROR')
            ->assertJsonValidationErrors([
                'title',
                'ends_at',
                'manager_id',
                'status',
                'collection_target',
                'currency_code',
            ]);

        $this->withToken($token)->postJson('/api/v1/events', [
            'title' => 'Objectif sans devise',
            'starts_at' => '2026-12-12T10:00:00Z',
            'collection_target' => '150.00',
        ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['target_currency_id']);

        $this->withToken($token)->postJson('/api/v1/events', [
            'title' => 'Devises incohérentes',
            'starts_at' => '2026-12-12T10:00:00Z',
            'collection_target' => '150.00',
            'target_currency_id' => $usd->id,
            'currency_code' => 'CDF',
        ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['currency_code']);
    }

    public function test_authorized_user_can_update_event_and_validate_partial_dates(): void
    {
        $user = $this->createUserWithRole('responsable_activites');
        $token = $user->createToken('mobile')->plainTextToken;

        $usd = Currency::query()->where('code', 'USD')->firstOrFail();

        $event = Event::factory()->create([
            'title' => 'Titre initial',
            'starts_at' => '2026-12-10 09:00:00',
            'ends_at' => '2026-12-10 12:00:00',
            'status' => Event::STATUS_PLANNED,
            'collection_target' => '300.00',
            'target_currency_id' => $usd->id,
        ]);

        // Tentative de modifier ends_at avant le starts_at existant sans envoyer starts_at.
        $this->withToken($token)
            ->putJson('/api/v1/events/'.$event->id, [
                'ends_at' => '2026-12-10T08:00:00Z',
            ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['ends_at']);

        // Tentative de modifier starts_at après le ends_at existant sans envoyer ends_at.
        $this->withToken($token)
            ->putJson('/api/v1/events/'.$event->id, [
                'starts_at' => '2026-12-10T13:00:00Z',
            ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['starts_at']);

        // Tentative de passer au statut cancelled via PUT.
        $this->withToken($token)
            ->putJson('/api/v1/events/'.$event->id, [
                'status' => Event::STATUS_CANCELLED,
            ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['status']);

        $response = $this->withToken($token)
            ->putJson('/api/v1/events/'.$event->id, [
                'title' => 'Titre mis à jour',
                'status' => Event::STATUS_IN_PROGRESS,
                'collection_target' => null,
            ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Événement mis à jour avec succès.')
            ->assertJsonPath('data.title', 'Titre mis à jour')
            ->assertJsonPath('data.status', Event::STATUS_IN_PROGRESS)
            ->assertJsonPath('data.collection_target', null)
            ->assertJsonPath('data.target_currency_id', null);

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $user->id,
            'action' => 'event.updated',
            'subject_type' => Event::class,
            'subject_id' => $event->id,
        ]);
    }

    public function test_authorized_user_can_cancel_event_and_preserve_linked_records(): void
    {
        $user = $this->createUserWithRole('admin_paroisse');
        $token = $user->createToken('mobile')->plainTextToken;

        $event = Event::factory()->create(['status' => Event::STATUS_PLANNED]);
        $contributionCategory = ContributionCategory::factory()->create();
        $expenseCategory = ExpenseCategory::factory()->create();
        $currency = Currency::query()->where('code', 'USD')->firstOrFail();

        $contribution = Contribution::factory()->create([
            'event_id' => $event->id,
            'category_id' => $contributionCategory->id,
            'currency_id' => $currency->id,
            'recorded_by' => $user->id,
        ]);

        $expense = Expense::factory()->create([
            'event_id' => $event->id,
            'category_id' => $expenseCategory->id,
            'currency_id' => $currency->id,
            'recorded_by' => $user->id,
        ]);

        $response = $this->withToken($token)
            ->postJson('/api/v1/events/'.$event->id.'/cancel', [
                'reason' => 'Événement reporté à une date ultérieure.',
            ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Événement annulé avec succès.')
            ->assertJsonPath('data.status', Event::STATUS_CANCELLED);

        $this->assertDatabaseHas('events', [
            'id' => $event->id,
            'status' => Event::STATUS_CANCELLED,
        ]);

        $this->assertDatabaseHas('contributions', [
            'id' => $contribution->id,
            'event_id' => $event->id,
        ]);

        $this->assertDatabaseHas('expenses', [
            'id' => $expense->id,
            'event_id' => $event->id,
        ]);

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $user->id,
            'action' => 'event.cancelled',
            'subject_type' => Event::class,
            'subject_id' => $event->id,
        ]);
    }

    public function test_cancelled_event_cannot_be_cancelled_again_or_updated(): void
    {
        $user = $this->createUserWithRole('secretaire');
        $token = $user->createToken('mobile')->plainTextToken;

        $event = Event::factory()->cancelled()->create();

        $this->withToken($token)
            ->postJson('/api/v1/events/'.$event->id.'/cancel')
            ->assertStatus(409)
            ->assertJsonPath('code', 'CONFLICT');

        $this->withToken($token)
            ->putJson('/api/v1/events/'.$event->id, ['title' => 'Nouveau titre'])
            ->assertStatus(409)
            ->assertJsonPath('code', 'CONFLICT');
    }

    public function test_permissions_are_enforced_on_event_endpoints(): void
    {
        $tresorier = $this->createUserWithRole('tresorier');
        $tresorierToken = $tresorier->createToken('mobile')->plainTextToken;

        $event = Event::factory()->create();

        $this->withToken($tresorierToken)
            ->getJson('/api/v1/events')
            ->assertOk();

        $this->withToken($tresorierToken)
            ->getJson('/api/v1/events/'.$event->id)
            ->assertOk();

        $this->withToken($tresorierToken)
            ->postJson('/api/v1/events', [
                'title' => 'Test non autorisé',
                'starts_at' => '2026-12-20T09:00:00Z',
            ])
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');

        $this->withToken($tresorierToken)
            ->putJson('/api/v1/events/'.$event->id, ['title' => 'Modif interdite'])
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');

        $this->withToken($tresorierToken)
            ->postJson('/api/v1/events/'.$event->id.'/cancel')
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_user_without_view_permission_cannot_list_or_view_events(): void
    {
        $this->seed();

        $event = Event::factory()->create();
        $noViewRole = Role::create(['name' => 'sans_acces_evenements', 'guard_name' => 'web']);
        $noAccessUser = User::factory()->create(['is_active' => true]);
        $noAccessUser->assignRole($noViewRole);
        $noAccessToken = $noAccessUser->createToken('mobile')->plainTextToken;

        $this->withToken($noAccessToken)
            ->getJson('/api/v1/events')
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');

        $this->withToken($noAccessToken)
            ->getJson('/api/v1/events/'.$event->id)
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_unauthenticated_users_are_rejected_on_all_event_endpoints(): void
    {
        $event = Event::factory()->create();

        $endpoints = [
            ['GET', '/api/v1/events'],
            ['POST', '/api/v1/events'],
            ['GET', '/api/v1/events/'.$event->id],
            ['PUT', '/api/v1/events/'.$event->id],
            ['POST', '/api/v1/events/'.$event->id.'/cancel'],
        ];

        foreach ($endpoints as [$method, $uri]) {
            $this->json($method, $uri)
                ->assertStatus(401)
                ->assertJsonPath('code', 'UNAUTHENTICATED');
        }
    }

    public function test_inactive_users_are_rejected_on_all_event_endpoints(): void
    {
        $inactive = $this->createUserWithRole('admin_paroisse', active: false);
        $inactiveToken = $inactive->createToken('mobile')->plainTextToken;
        $event = Event::factory()->create();

        $endpoints = [
            ['GET', '/api/v1/events'],
            ['POST', '/api/v1/events'],
            ['GET', '/api/v1/events/'.$event->id],
            ['PUT', '/api/v1/events/'.$event->id],
            ['POST', '/api/v1/events/'.$event->id.'/cancel'],
        ];

        foreach ($endpoints as [$method, $uri]) {
            $this->withToken($inactiveToken)
                ->json($method, $uri)
                ->assertStatus(403)
                ->assertJsonPath('code', 'ACCOUNT_INACTIVE');
        }
    }
}
