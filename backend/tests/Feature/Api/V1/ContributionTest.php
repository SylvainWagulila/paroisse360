<?php

namespace Tests\Feature\Api\V1;

use App\Models\ActivityLog;
use App\Models\Contribution;
use App\Models\ContributionCategory;
use App\Models\Currency;
use App\Models\Event;
use App\Models\Member;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Spatie\Permission\Models\Role;
use Tests\TestCase;

class ContributionTest extends TestCase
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

    private function seededCategory(string $slug = 'tithe'): ContributionCategory
    {
        return ContributionCategory::query()->where('slug', $slug)->firstOrFail();
    }

    private function seededCurrency(string $code = 'USD'): Currency
    {
        return Currency::query()->where('code', $code)->firstOrFail();
    }

    public function test_authorized_user_can_list_contributions_with_pagination(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        Contribution::factory()->count(18)->create();

        $response = $this->withToken($token)
            ->getJson('/api/v1/contributions?per_page=10&page=2');

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('meta.current_page', 2)
            ->assertJsonPath('meta.per_page', 10)
            ->assertJsonPath('meta.total', 18)
            ->assertJsonPath('meta.last_page', 2);

        $this->assertCount(8, $response->json('data'));
    }

    public function test_list_supports_search_filters_and_sorting(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $usd = $this->seededCurrency('USD');
        $cdf = $this->seededCurrency('CDF');
        $tithe = $this->seededCategory('tithe');
        $donation = $this->seededCategory('donation');

        $member = Member::factory()->create([
            'member_number' => 'MEM-000101',
            'last_name' => 'Mugabo',
            'post_name' => 'Kambale',
            'first_name' => 'Jean',
        ]);
        $otherMember = Member::factory()->create([
            'member_number' => 'MEM-000102',
            'last_name' => 'Kabuya',
            'first_name' => 'Marie',
        ]);

        $event = Event::factory()->create();
        $otherEvent = Event::factory()->create();

        $matching = Contribution::factory()->create([
            'reference' => 'CON-202612-000123',
            'member_id' => $member->id,
            'category_id' => $tithe->id,
            'event_id' => $event->id,
            'currency_id' => $usd->id,
            'amount' => '50.00',
            'contributed_at' => '2026-12-15 10:00:00',
            'payment_method' => Contribution::PAYMENT_CASH,
            'status' => Contribution::STATUS_ACTIVE,
            'recorded_by' => $user->id,
        ]);

        $other = Contribution::factory()->create([
            'reference' => 'CON-202611-000124',
            'member_id' => $otherMember->id,
            'category_id' => $donation->id,
            'event_id' => $otherEvent->id,
            'currency_id' => $cdf->id,
            'amount' => '75.00',
            'contributed_at' => '2026-11-10 09:30:00',
            'payment_method' => Contribution::PAYMENT_MOBILE_MONEY,
            'status' => Contribution::STATUS_CANCELLED,
            'recorded_by' => $user->id,
        ]);

        $this->withToken($token)
            ->getJson('/api/v1/contributions')
            ->assertOk()
            ->assertJsonPath('meta.total', 2);

        $this->withToken($token)
            ->getJson('/api/v1/contributions?search=CON-202612-000123')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id)
            ->assertJsonPath('data.0.member.full_name', 'Mugabo Kambale Jean')
            ->assertJsonPath('data.0.category.name', 'Dîme')
            ->assertJsonPath('data.0.currency.code', 'USD');

        $this->withToken($token)
            ->getJson('/api/v1/contributions?search=Mugabo')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/contributions?search=MEM-000101')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/contributions?category_id='.$tithe->id)
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/contributions?member_id='.$member->id)
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/contributions?event_id='.$otherEvent->id)
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $other->id);

        $this->withToken($token)
            ->getJson('/api/v1/contributions?payment_method='.Contribution::PAYMENT_MOBILE_MONEY)
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $other->id);

        $this->withToken($token)
            ->getJson('/api/v1/contributions?currency_code=usd')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/contributions?status=cancelled')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $other->id);

        $this->withToken($token)
            ->getJson('/api/v1/contributions?start_date=2026-12-01&end_date=2026-12-31')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $sorted = $this->withToken($token)
            ->getJson('/api/v1/contributions?sort_by=amount&sort_order=asc')
            ->assertOk();

        $this->assertSame($matching->id, $sorted->json('data.0.id'));
    }

    public function test_list_validates_query_parameters(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $this->withToken($token)
            ->getJson('/api/v1/contributions?status=archived&per_page=500&start_date=2026-12-20&end_date=2026-12-10&sort_by=unknown&category_id=999999&currency_code=US&payment_method=cheque')
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_ERROR')
            ->assertJsonValidationErrors([
                'status',
                'per_page',
                'end_date',
                'sort_by',
                'category_id',
                'currency_code',
                'payment_method',
            ]);
    }

    public function test_authorized_user_can_view_contribution_details_without_sensitive_data(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $member = Member::factory()->create([
            'member_number' => 'MEM-000201',
            'last_name' => 'Mugabo',
            'post_name' => null,
            'first_name' => 'Jean',
            'email' => 'jean.mugabo@example.com',
        ]);
        $event = Event::factory()->create(['title' => 'Culte dominical']);
        $currency = $this->seededCurrency('USD');
        $category = $this->seededCategory('tithe');

        $contribution = Contribution::factory()->create([
            'reference' => 'CON-202612-000250',
            'member_id' => $member->id,
            'category_id' => $category->id,
            'event_id' => $event->id,
            'currency_id' => $currency->id,
            'amount' => '1200.50',
            'contributed_at' => '2026-12-01 08:00:00',
            'payment_method' => Contribution::PAYMENT_CASH,
            'recorded_by' => $user->id,
        ]);

        $response = $this->withToken($token)
            ->getJson('/api/v1/contributions/'.$contribution->id);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.id', $contribution->id)
            ->assertJsonPath('data.reference', 'CON-202612-000250')
            ->assertJsonPath('data.member_id', $member->id)
            ->assertJsonPath('data.member.member_number', 'MEM-000201')
            ->assertJsonPath('data.member.full_name', 'Mugabo Jean')
            ->assertJsonPath('data.category.name', 'Dîme')
            ->assertJsonPath('data.event.title', 'Culte dominical')
            ->assertJsonPath('data.currency.code', 'USD')
            ->assertJsonPath('data.amount', '1200.50')
            ->assertJsonPath('data.recorded_by', $user->id)
            ->assertJsonPath('data.recorded_by_user.name', $user->name)
            ->assertJsonPath('data.status', Contribution::STATUS_ACTIVE)
            ->assertJsonMissingPath('data.member.email')
            ->assertJsonMissingPath('data.recorded_by_user.email');

        $this->assertStringStartsWith('2026-12-01T08:00:00', (string) $response->json('data.contributed_at'));
    }

    public function test_non_existent_contribution_returns_not_found(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $this->withToken($token)
            ->getJson('/api/v1/contributions/999999')
            ->assertStatus(404)
            ->assertJsonPath('code', 'NOT_FOUND');

        $this->withToken($token)
            ->putJson('/api/v1/contributions/999999', ['amount' => '10.00'])
            ->assertStatus(404)
            ->assertJsonPath('code', 'NOT_FOUND');

        $this->withToken($token)
            ->postJson('/api/v1/contributions/999999/cancel', ['reason' => 'Annulation'])
            ->assertStatus(404)
            ->assertJsonPath('code', 'NOT_FOUND');
    }

    public function test_authorized_user_can_create_contribution_with_currency_code_and_default_date(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $member = Member::factory()->create();
        $event = Event::factory()->create();
        $category = $this->seededCategory('tithe');
        $usd = $this->seededCurrency('USD');

        $response = $this->withToken($token)->postJson('/api/v1/contributions', [
            'member_id' => $member->id,
            'category_id' => $category->id,
            'event_id' => $event->id,
            'amount' => '50.00',
            'currency_code' => 'usd',
            'contribution_date' => '2026-11-28',
            'payment_method' => Contribution::PAYMENT_CASH,
            'notes' => 'Contribution dominicale',
        ]);

        $response->assertStatus(201)
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Contribution enregistrée avec succès.')
            ->assertJsonPath('data.member_id', $member->id)
            ->assertJsonPath('data.category_id', $category->id)
            ->assertJsonPath('data.event_id', $event->id)
            ->assertJsonPath('data.currency_id', $usd->id)
            ->assertJsonPath('data.currency.code', 'USD')
            ->assertJsonPath('data.amount', '50.00')
            ->assertJsonPath('data.payment_method', Contribution::PAYMENT_CASH)
            ->assertJsonPath('data.notes', 'Contribution dominicale')
            ->assertJsonPath('data.recorded_by', $user->id)
            ->assertJsonPath('data.status', Contribution::STATUS_ACTIVE)
            ->assertJsonPath('data.cancelled_at', null);

        $reference = (string) $response->json('data.reference');
        $this->assertMatchesRegularExpression('/^CON-\d{6}-\d{6}$/', $reference);
        $this->assertStringStartsWith('2026-11-28T00:00:00', (string) $response->json('data.contributed_at'));

        $contributionId = (int) $response->json('data.id');

        $this->assertDatabaseHas('contributions', [
            'id' => $contributionId,
            'reference' => $reference,
            'member_id' => $member->id,
            'category_id' => $category->id,
            'event_id' => $event->id,
            'currency_id' => $usd->id,
            'payment_method' => Contribution::PAYMENT_CASH,
            'recorded_by' => $user->id,
            'status' => Contribution::STATUS_ACTIVE,
        ]);

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $user->id,
            'action' => 'contribution.created',
            'subject_type' => Contribution::class,
            'subject_id' => $contributionId,
        ]);

        $anonymous = $this->withToken($token)->postJson('/api/v1/contributions', [
            'category_id' => $category->id,
            'amount' => '25.50',
            'currency_id' => $usd->id,
            'payment_method' => Contribution::PAYMENT_OTHER,
        ]);

        $anonymous->assertStatus(201)
            ->assertJsonPath('data.member_id', null)
            ->assertJsonPath('data.member', null)
            ->assertJsonPath('data.event_id', null)
            ->assertJsonPath('data.amount', '25.50');

        $this->assertNotNull($anonymous->json('data.contributed_at'));
        $this->assertMatchesRegularExpression('/^CON-\d{6}-\d{6}$/', (string) $anonymous->json('data.reference'));
    }

    public function test_create_contribution_validates_references_amounts_currencies_and_dates(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $category = $this->seededCategory('tithe');
        $usd = $this->seededCurrency('USD');
        $inactiveCategory = ContributionCategory::factory()->create(['is_active' => false]);
        $inactiveCurrency = Currency::factory()->inactive()->create(['code' => 'EUR']);
        $cancelledEvent = Event::factory()->cancelled()->create();

        $basePayload = [
            'category_id' => $category->id,
            'amount' => '10.00',
            'currency_code' => 'USD',
            'payment_method' => Contribution::PAYMENT_CASH,
        ];

        $this->withToken($token)->postJson('/api/v1/contributions', [])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['category_id', 'amount', 'currency_code', 'payment_method']);

        foreach (['0.00', '-10.00', '10.999', 'not-a-number', '99999999999999.99'] as $invalidAmount) {
            $this->withToken($token)->postJson('/api/v1/contributions', array_merge($basePayload, [
                'amount' => $invalidAmount,
            ]))
                ->assertStatus(422)
                ->assertJsonValidationErrors(['amount']);
        }

        $this->withToken($token)->postJson('/api/v1/contributions', array_merge($basePayload, [
            'category_id' => $inactiveCategory->id,
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['category_id']);

        $this->withToken($token)->postJson('/api/v1/contributions', array_merge($basePayload, [
            'currency_code' => $inactiveCurrency->code,
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['currency_code']);

        $this->withToken($token)->postJson('/api/v1/contributions', array_merge($basePayload, [
            'member_id' => 999999,
            'event_id' => 999999,
            'payment_method' => 'cheque',
            'contributed_at' => 'not-a-date',
            'notes' => str_repeat('a', 5001),
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['member_id', 'event_id', 'payment_method', 'contributed_at', 'notes']);

        $this->withToken($token)->postJson('/api/v1/contributions', array_merge($basePayload, [
            'event_id' => $cancelledEvent->id,
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['event_id']);

        $this->withToken($token)->postJson('/api/v1/contributions', array_merge($basePayload, [
            'currency_id' => $usd->id,
            'currency_code' => 'CDF',
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['currency_code']);

        $this->withToken($token)->postJson('/api/v1/contributions', array_merge($basePayload, [
            'contributed_at' => '2026-11-28T00:00:00Z',
            'contribution_date' => '2026-11-29',
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['contribution_date']);

        $this->withToken($token)->postJson('/api/v1/contributions', array_merge($basePayload, [
            'reference' => 'CON-FORCED',
            'status' => Contribution::STATUS_CANCELLED,
            'recorded_by' => 999999,
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['reference', 'status', 'recorded_by']);
    }

    public function test_authorized_user_can_update_contribution_and_changes_are_audited(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $tithe = $this->seededCategory('tithe');
        $donation = $this->seededCategory('donation');
        $usd = $this->seededCurrency('USD');
        $cdf = $this->seededCurrency('CDF');
        $member = Member::factory()->create();
        $event = Event::factory()->create();

        $contribution = Contribution::factory()->create([
            'member_id' => $member->id,
            'category_id' => $tithe->id,
            'event_id' => $event->id,
            'currency_id' => $usd->id,
            'amount' => '50.00',
            'contributed_at' => '2026-11-28 09:00:00',
            'payment_method' => Contribution::PAYMENT_CASH,
            'notes' => 'Note initiale',
            'recorded_by' => $user->id,
            'status' => Contribution::STATUS_ACTIVE,
        ]);

        $originalReference = $contribution->reference;

        $response = $this->withToken($token)
            ->putJson('/api/v1/contributions/'.$contribution->id, [
                'member_id' => null,
                'category_id' => $donation->id,
                'event_id' => null,
                'amount' => '75.50',
                'currency_code' => 'cdf',
                'contributed_at' => '2026-12-01T10:00:00Z',
                'payment_method' => Contribution::PAYMENT_BANK_TRANSFER,
                'notes' => 'Note corrigée',
            ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Contribution mise à jour avec succès.')
            ->assertJsonPath('data.member_id', null)
            ->assertJsonPath('data.category_id', $donation->id)
            ->assertJsonPath('data.event_id', null)
            ->assertJsonPath('data.amount', '75.50')
            ->assertJsonPath('data.currency_id', $cdf->id)
            ->assertJsonPath('data.payment_method', Contribution::PAYMENT_BANK_TRANSFER)
            ->assertJsonPath('data.notes', 'Note corrigée')
            ->assertJsonPath('data.recorded_by', $user->id)
            ->assertJsonPath('data.status', Contribution::STATUS_ACTIVE)
            ->assertJsonPath('data.reference', $originalReference);

        $this->assertStringStartsWith('2026-12-01T10:00:00', (string) $response->json('data.contributed_at'));

        $this->assertDatabaseHas('contributions', [
            'id' => $contribution->id,
            'member_id' => null,
            'category_id' => $donation->id,
            'event_id' => null,
            'currency_id' => $cdf->id,
            'payment_method' => Contribution::PAYMENT_BANK_TRANSFER,
            'recorded_by' => $user->id,
            'status' => Contribution::STATUS_ACTIVE,
            'reference' => $originalReference,
        ]);

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $user->id,
            'action' => 'contribution.updated',
            'subject_type' => Contribution::class,
            'subject_id' => $contribution->id,
        ]);
    }

    public function test_update_contribution_validates_payload_and_protects_server_managed_fields(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $contribution = Contribution::factory()->create([
            'recorded_by' => $user->id,
            'status' => Contribution::STATUS_ACTIVE,
            'amount' => '50.00',
        ]);

        $this->withToken($token)
            ->putJson('/api/v1/contributions/'.$contribution->id, ['amount' => '0.00'])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['amount']);

        $this->withToken($token)
            ->putJson('/api/v1/contributions/'.$contribution->id, ['amount' => '10.999'])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['amount']);

        $this->withToken($token)
            ->putJson('/api/v1/contributions/'.$contribution->id, [
                'reference' => 'CON-FORCED',
                'status' => Contribution::STATUS_CANCELLED,
                'recorded_by' => 999999,
                'cancelled_at' => '2026-12-01T00:00:00Z',
                'cancelled_by' => 999999,
                'cancellation_reason' => 'Forcée',
            ])
            ->assertStatus(422)
            ->assertJsonValidationErrors([
                'reference',
                'status',
                'recorded_by',
                'cancelled_at',
                'cancelled_by',
                'cancellation_reason',
            ]);

        $this->assertDatabaseHas('contributions', [
            'id' => $contribution->id,
            'reference' => $contribution->reference,
            'recorded_by' => $user->id,
            'status' => Contribution::STATUS_ACTIVE,
        ]);
    }

    public function test_authorized_user_can_cancel_contribution_and_history_is_preserved(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $contribution = Contribution::factory()->create([
            'recorded_by' => $user->id,
            'status' => Contribution::STATUS_ACTIVE,
        ]);

        $this->withToken($token)
            ->postJson('/api/v1/contributions/'.$contribution->id.'/cancel')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['reason']);

        $response = $this->withToken($token)
            ->postJson('/api/v1/contributions/'.$contribution->id.'/cancel', [
                'reason' => 'Erreur de saisie du montant.',
            ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Contribution annulée avec succès.')
            ->assertJsonPath('data.status', Contribution::STATUS_CANCELLED)
            ->assertJsonPath('data.cancelled_by', $user->id)
            ->assertJsonPath('data.cancellation_reason', 'Erreur de saisie du montant.');

        $this->assertNotNull($response->json('data.cancelled_at'));

        $this->assertDatabaseHas('contributions', [
            'id' => $contribution->id,
            'status' => Contribution::STATUS_CANCELLED,
            'cancelled_by' => $user->id,
            'cancellation_reason' => 'Erreur de saisie du montant.',
        ]);

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $user->id,
            'action' => 'contribution.cancelled',
            'subject_type' => Contribution::class,
            'subject_id' => $contribution->id,
        ]);

        $this->withToken($token)
            ->postJson('/api/v1/contributions/'.$contribution->id.'/cancel', [
                'reason' => 'Deuxième annulation.',
            ])
            ->assertStatus(409)
            ->assertJsonPath('code', 'CONFLICT');

        $this->withToken($token)
            ->putJson('/api/v1/contributions/'.$contribution->id, ['amount' => '10.00'])
            ->assertStatus(409)
            ->assertJsonPath('code', 'CONFLICT');
    }

    public function test_contribution_amounts_keep_precision_and_currencies_are_never_mixed(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $category = $this->seededCategory('tithe');
        $usd = $this->seededCurrency('USD');
        $cdf = $this->seededCurrency('CDF');

        $usdResponse = $this->withToken($token)->postJson('/api/v1/contributions', [
            'category_id' => $category->id,
            'amount' => '1234567890123.45',
            'currency_code' => 'USD',
            'payment_method' => Contribution::PAYMENT_BANK_TRANSFER,
        ])->assertStatus(201);

        $this->assertSame('1234567890123.45', $usdResponse->json('data.amount'));
        $this->assertSame($usd->id, $usdResponse->json('data.currency_id'));
        $this->assertSame('USD', $usdResponse->json('data.currency.code'));

        $cdfResponse = $this->withToken($token)->postJson('/api/v1/contributions', [
            'category_id' => $category->id,
            'amount' => '500000.00',
            'currency_code' => 'CDF',
            'payment_method' => Contribution::PAYMENT_CASH,
        ])->assertStatus(201);

        $this->assertSame('500000.00', $cdfResponse->json('data.amount'));
        $this->assertSame($cdf->id, $cdfResponse->json('data.currency_id'));

        $this->withToken($token)
            ->getJson('/api/v1/contributions?currency_code=USD')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $usdResponse->json('data.id'));

        $this->withToken($token)
            ->getJson('/api/v1/contributions?currency_code=CDF')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $cdfResponse->json('data.id'));

        $references = [];
        for ($i = 0; $i < 3; $i++) {
            $response = $this->withToken($token)->postJson('/api/v1/contributions', [
                'category_id' => $category->id,
                'amount' => '10.00',
                'currency_code' => 'USD',
                'payment_method' => Contribution::PAYMENT_CASH,
            ])->assertStatus(201);

            $references[] = $response->json('data.reference');
        }

        $this->assertCount(3, array_unique($references));
        $this->assertSame(5, Contribution::query()->count());
    }

    public function test_failed_creation_does_not_persist_contribution_or_audit_log(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $this->withToken($token)->postJson('/api/v1/contributions', [
            'category_id' => $this->seededCategory('tithe')->id,
            'amount' => '0.00',
            'currency_code' => 'USD',
            'payment_method' => Contribution::PAYMENT_CASH,
        ])->assertStatus(422);

        $this->assertSame(0, Contribution::query()->count());
        $this->assertSame(0, ActivityLog::query()->where('action', 'contribution.created')->count());
    }

    public function test_tresorier_can_manage_contributions(): void
    {
        $tresorier = $this->createUserWithRole('tresorier');
        $token = $tresorier->createToken('mobile')->plainTextToken;

        $category = $this->seededCategory('tithe');
        $currency = $this->seededCurrency('USD');
        $contribution = Contribution::factory()->create(['recorded_by' => $tresorier->id]);

        $this->withToken($token)->getJson('/api/v1/contributions')->assertOk();
        $this->withToken($token)->getJson('/api/v1/contributions/'.$contribution->id)->assertOk();

        $this->withToken($token)->postJson('/api/v1/contributions', [
            'category_id' => $category->id,
            'amount' => '10.00',
            'currency_code' => $currency->code,
            'payment_method' => Contribution::PAYMENT_CASH,
        ])->assertStatus(201);

        $this->withToken($token)
            ->putJson('/api/v1/contributions/'.$contribution->id, ['amount' => '20.00'])
            ->assertOk();

        $this->withToken($token)
            ->postJson('/api/v1/contributions/'.$contribution->id.'/cancel', ['reason' => 'Test'])
            ->assertOk();
    }

    public function test_secretaire_cannot_access_contribution_endpoints(): void
    {
        $secretaire = $this->createUserWithRole('secretaire');
        $token = $secretaire->createToken('mobile')->plainTextToken;

        $contribution = Contribution::factory()->create();

        $this->assertFalse($secretaire->hasPermissionTo('contributions.view'));

        foreach ([
            ['GET', '/api/v1/contributions'],
            ['POST', '/api/v1/contributions'],
            ['GET', '/api/v1/contributions/'.$contribution->id],
            ['PUT', '/api/v1/contributions/'.$contribution->id],
            ['POST', '/api/v1/contributions/'.$contribution->id.'/cancel'],
        ] as [$method, $uri]) {
            $this->withToken($token)
                ->json($method, $uri)
                ->assertStatus(403)
                ->assertJsonPath('code', 'FORBIDDEN');
        }
    }

    public function test_responsable_activites_can_view_but_not_modify_contributions(): void
    {
        $responsable = $this->createUserWithRole('responsable_activites');
        $token = $responsable->createToken('mobile')->plainTextToken;

        $category = $this->seededCategory('tithe');
        $currency = $this->seededCurrency('USD');
        $contribution = Contribution::factory()->create();

        $this->withToken($token)->getJson('/api/v1/contributions')->assertOk();
        $this->withToken($token)->getJson('/api/v1/contributions/'.$contribution->id)->assertOk();

        $this->withToken($token)
            ->postJson('/api/v1/contributions', [
                'category_id' => $category->id,
                'amount' => '10.00',
                'currency_code' => $currency->code,
                'payment_method' => Contribution::PAYMENT_CASH,
            ])
            ->assertStatus(403);

        $this->withToken($token)
            ->putJson('/api/v1/contributions/'.$contribution->id, ['amount' => '20.00'])
            ->assertStatus(403);

        $this->withToken($token)
            ->postJson('/api/v1/contributions/'.$contribution->id.'/cancel', ['reason' => 'Test'])
            ->assertStatus(403);
    }

    public function test_user_without_view_permission_cannot_list_or_view_contributions(): void
    {
        $this->seed();

        $contribution = Contribution::factory()->create();
        $noViewRole = Role::create(['name' => 'sans_acces_contributions', 'guard_name' => 'web']);
        $noAccessUser = User::factory()->create(['is_active' => true]);
        $noAccessUser->assignRole($noViewRole);
        $noAccessToken = $noAccessUser->createToken('mobile')->plainTextToken;

        $this->withToken($noAccessToken)
            ->getJson('/api/v1/contributions')
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');

        $this->withToken($noAccessToken)
            ->getJson('/api/v1/contributions/'.$contribution->id)
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_unauthenticated_users_are_rejected_on_all_contribution_endpoints(): void
    {
        $contribution = Contribution::factory()->create();

        $endpoints = [
            ['GET', '/api/v1/contributions'],
            ['POST', '/api/v1/contributions'],
            ['GET', '/api/v1/contributions/'.$contribution->id],
            ['PUT', '/api/v1/contributions/'.$contribution->id],
            ['POST', '/api/v1/contributions/'.$contribution->id.'/cancel'],
        ];

        foreach ($endpoints as [$method, $uri]) {
            $this->json($method, $uri)
                ->assertStatus(401)
                ->assertJsonPath('code', 'UNAUTHENTICATED');
        }
    }

    public function test_inactive_users_are_rejected_on_all_contribution_endpoints(): void
    {
        $inactive = $this->createUserWithRole('admin_paroisse', active: false);
        $inactiveToken = $inactive->createToken('mobile')->plainTextToken;
        $contribution = Contribution::factory()->create();

        $endpoints = [
            ['GET', '/api/v1/contributions'],
            ['POST', '/api/v1/contributions'],
            ['GET', '/api/v1/contributions/'.$contribution->id],
            ['PUT', '/api/v1/contributions/'.$contribution->id],
            ['POST', '/api/v1/contributions/'.$contribution->id.'/cancel'],
        ];

        foreach ($endpoints as [$method, $uri]) {
            $this->withToken($inactiveToken)
                ->json($method, $uri)
                ->assertStatus(403)
                ->assertJsonPath('code', 'ACCOUNT_INACTIVE');
        }
    }
}
