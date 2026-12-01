<?php

namespace Tests\Feature\Api\V1;

use App\Models\ActivityLog;
use App\Models\Currency;
use App\Models\Event;
use App\Models\Expense;
use App\Models\ExpenseCategory;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Spatie\Permission\Models\Role;
use Tests\TestCase;

class ExpenseTest extends TestCase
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

    private function seededCategory(string $slug = 'operations'): ExpenseCategory
    {
        return ExpenseCategory::query()->where('slug', $slug)->firstOrFail();
    }

    private function seededCurrency(string $code = 'USD'): Currency
    {
        return Currency::query()->where('code', $code)->firstOrFail();
    }

    public function test_authorized_user_can_list_expenses_with_pagination(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        Expense::factory()->count(18)->create();

        $response = $this->withToken($token)
            ->getJson('/api/v1/expenses?per_page=10&page=2');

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
        $equipment = $this->seededCategory('equipment');
        $utilities = $this->seededCategory('utilities');

        $event = Event::factory()->create(['title' => 'Culte dominical']);
        $otherEvent = Event::factory()->create(['title' => 'Réunion paroissiale']);

        $matching = Expense::factory()->create([
            'reference' => 'EXP-202612-000123',
            'label' => 'Achat de matériel',
            'category_id' => $equipment->id,
            'event_id' => $event->id,
            'currency_id' => $usd->id,
            'amount' => '75.00',
            'spent_at' => '2026-12-15 10:00:00',
            'payment_method' => Expense::PAYMENT_CASH,
            'description' => 'Matériel pour les activités',
            'recorded_by' => $user->id,
            'status' => Expense::STATUS_ACTIVE,
        ]);

        $other = Expense::factory()->create([
            'reference' => 'EXP-202611-000124',
            'label' => 'Facture eau',
            'category_id' => $utilities->id,
            'event_id' => $otherEvent->id,
            'currency_id' => $cdf->id,
            'amount' => '50000.00',
            'spent_at' => '2026-11-10 09:30:00',
            'payment_method' => Expense::PAYMENT_MOBILE_MONEY,
            'description' => null,
            'recorded_by' => $user->id,
            'status' => Expense::STATUS_CANCELLED,
        ]);

        $this->withToken($token)
            ->getJson('/api/v1/expenses')
            ->assertOk()
            ->assertJsonPath('meta.total', 2);

        $this->withToken($token)
            ->getJson('/api/v1/expenses?search=EXP-202612-000123')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id)
            ->assertJsonPath('data.0.category.name', 'Matériel')
            ->assertJsonPath('data.0.currency.code', 'USD');

        $this->withToken($token)
            ->getJson('/api/v1/expenses?search='.urlencode('Achat de matériel'))
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/expenses?search='.urlencode('activités'))
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/expenses?search=Culte')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/expenses?category_id='.$equipment->id)
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/expenses?event_id='.$otherEvent->id)
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $other->id);

        $this->withToken($token)
            ->getJson('/api/v1/expenses?payment_method='.Expense::PAYMENT_MOBILE_MONEY)
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $other->id);

        $this->withToken($token)
            ->getJson('/api/v1/expenses?currency_code=usd')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $this->withToken($token)
            ->getJson('/api/v1/expenses?status=cancelled')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $other->id);

        $this->withToken($token)
            ->getJson('/api/v1/expenses?start_date=2026-12-01&end_date=2026-12-31')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $matching->id);

        $sorted = $this->withToken($token)
            ->getJson('/api/v1/expenses?sort_by=amount&sort_order=asc')
            ->assertOk();

        $this->assertSame($matching->id, $sorted->json('data.0.id'));

        $sortedByLabel = $this->withToken($token)
            ->getJson('/api/v1/expenses?sort_by=label&sort_order=asc')
            ->assertOk();

        $this->assertSame($matching->id, $sortedByLabel->json('data.0.id'));
    }

    public function test_list_validates_query_parameters(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $this->withToken($token)
            ->getJson('/api/v1/expenses?status=archived&per_page=500&start_date=2026-12-20&end_date=2026-12-10&sort_by=unknown&category_id=999999&currency_code=US&payment_method=cheque')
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

    public function test_authorized_user_can_view_expense_details_without_sensitive_data(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $event = Event::factory()->create(['title' => 'Culte dominical']);
        $currency = $this->seededCurrency('USD');
        $category = $this->seededCategory('equipment');

        $expense = Expense::factory()->create([
            'reference' => 'EXP-202612-000250',
            'label' => 'Achat de matériel',
            'category_id' => $category->id,
            'event_id' => $event->id,
            'currency_id' => $currency->id,
            'amount' => '1200.50',
            'spent_at' => '2026-12-01 08:00:00',
            'payment_method' => Expense::PAYMENT_CASH,
            'description' => 'Achat de matériel pour les activités.',
            'recorded_by' => $user->id,
        ]);

        $response = $this->withToken($token)
            ->getJson('/api/v1/expenses/'.$expense->id);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.id', $expense->id)
            ->assertJsonPath('data.reference', 'EXP-202612-000250')
            ->assertJsonPath('data.label', 'Achat de matériel')
            ->assertJsonPath('data.category.name', 'Matériel')
            ->assertJsonPath('data.event.title', 'Culte dominical')
            ->assertJsonPath('data.currency.code', 'USD')
            ->assertJsonPath('data.amount', '1200.50')
            ->assertJsonPath('data.payment_method', Expense::PAYMENT_CASH)
            ->assertJsonPath('data.description', 'Achat de matériel pour les activités.')
            ->assertJsonPath('data.recorded_by', $user->id)
            ->assertJsonPath('data.recorded_by_user.name', $user->name)
            ->assertJsonPath('data.status', Expense::STATUS_ACTIVE)
            ->assertJsonPath('data.cancelled_at', null)
            ->assertJsonMissingPath('data.recorded_by_user.email');

        $this->assertStringStartsWith('2026-12-01T08:00:00', (string) $response->json('data.spent_at'));
    }

    public function test_non_existent_expense_returns_not_found(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $this->withToken($token)
            ->getJson('/api/v1/expenses/999999')
            ->assertStatus(404)
            ->assertJsonPath('code', 'NOT_FOUND');

        $this->withToken($token)
            ->putJson('/api/v1/expenses/999999', ['amount' => '10.00'])
            ->assertStatus(404)
            ->assertJsonPath('code', 'NOT_FOUND');

        $this->withToken($token)
            ->postJson('/api/v1/expenses/999999/cancel', ['reason' => 'Annulation'])
            ->assertStatus(404)
            ->assertJsonPath('code', 'NOT_FOUND');
    }

    public function test_authorized_user_can_create_expense_with_currency_code_and_date_alias(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $event = Event::factory()->create();
        $category = $this->seededCategory('equipment');
        $usd = $this->seededCurrency('USD');

        $response = $this->withToken($token)->postJson('/api/v1/expenses', [
            'label' => 'Achat de matériel',
            'category_id' => $category->id,
            'event_id' => $event->id,
            'amount' => '75.00',
            'currency_code' => 'usd',
            'expense_date' => '2026-11-28',
            'payment_method' => Expense::PAYMENT_CASH,
            'description' => 'Achat de matériel pour les activités.',
        ]);

        $response->assertStatus(201)
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Dépense enregistrée avec succès.')
            ->assertJsonPath('data.label', 'Achat de matériel')
            ->assertJsonPath('data.category_id', $category->id)
            ->assertJsonPath('data.event_id', $event->id)
            ->assertJsonPath('data.currency_id', $usd->id)
            ->assertJsonPath('data.currency.code', 'USD')
            ->assertJsonPath('data.amount', '75.00')
            ->assertJsonPath('data.payment_method', Expense::PAYMENT_CASH)
            ->assertJsonPath('data.description', 'Achat de matériel pour les activités.')
            ->assertJsonPath('data.receipt_path', null)
            ->assertJsonPath('data.recorded_by', $user->id)
            ->assertJsonPath('data.status', Expense::STATUS_ACTIVE)
            ->assertJsonPath('data.cancelled_at', null);

        $reference = (string) $response->json('data.reference');
        $this->assertMatchesRegularExpression('/^EXP-\d{6}-\d{6}$/', $reference);
        $this->assertStringStartsWith('2026-11-28T00:00:00', (string) $response->json('data.spent_at'));

        $expenseId = (int) $response->json('data.id');

        $this->assertDatabaseHas('expenses', [
            'id' => $expenseId,
            'reference' => $reference,
            'label' => 'Achat de matériel',
            'category_id' => $category->id,
            'event_id' => $event->id,
            'currency_id' => $usd->id,
            'payment_method' => Expense::PAYMENT_CASH,
            'recorded_by' => $user->id,
            'status' => Expense::STATUS_ACTIVE,
        ]);

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $user->id,
            'action' => 'expense.created',
            'subject_type' => Expense::class,
            'subject_id' => $expenseId,
        ]);

        $withoutEvent = $this->withToken($token)->postJson('/api/v1/expenses', [
            'label' => 'Facture eau',
            'category_id' => $this->seededCategory('utilities')->id,
            'amount' => '25.50',
            'currency_id' => $usd->id,
            'spent_at' => '2026-11-29T09:00:00Z',
            'payment_method' => Expense::PAYMENT_OTHER,
            'notes' => 'Note transmise comme description.',
        ]);

        $withoutEvent->assertStatus(201)
            ->assertJsonPath('data.event_id', null)
            ->assertJsonPath('data.event', null)
            ->assertJsonPath('data.amount', '25.50')
            ->assertJsonPath('data.description', 'Note transmise comme description.');

        $this->assertMatchesRegularExpression('/^EXP-\d{6}-\d{6}$/', (string) $withoutEvent->json('data.reference'));
    }

    public function test_create_expense_validates_references_amounts_currencies_dates_and_categories(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $category = $this->seededCategory('operations');
        $inactiveCategory = ExpenseCategory::factory()->create(['is_active' => false]);
        $inactiveCurrency = Currency::factory()->inactive()->create(['code' => 'EUR']);
        $cancelledEvent = Event::factory()->cancelled()->create();
        $activeCurrency = $this->seededCurrency('USD');

        $basePayload = [
            'label' => 'Dépense de test',
            'category_id' => $category->id,
            'amount' => '10.00',
            'currency_code' => 'USD',
            'expense_date' => '2026-11-28',
            'payment_method' => Expense::PAYMENT_CASH,
        ];

        $this->withToken($token)->postJson('/api/v1/expenses', [])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['label', 'category_id', 'amount', 'currency_code', 'payment_method', 'spent_at']);

        foreach (['0.00', '-10.00', '10.999', 'not-a-number', '99999999999999.99'] as $invalidAmount) {
            $this->withToken($token)->postJson('/api/v1/expenses', array_merge($basePayload, [
                'amount' => $invalidAmount,
            ]))
                ->assertStatus(422)
                ->assertJsonValidationErrors(['amount']);
        }

        $this->withToken($token)->postJson('/api/v1/expenses', array_merge($basePayload, [
            'category_id' => $inactiveCategory->id,
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['category_id']);

        $this->withToken($token)->postJson('/api/v1/expenses', array_merge($basePayload, [
            'currency_code' => $inactiveCurrency->code,
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['currency_code']);

        $this->withToken($token)->postJson('/api/v1/expenses', array_merge($basePayload, [
            'category_id' => 999999,
            'event_id' => 999999,
            'payment_method' => 'cheque',
            'spent_at' => 'not-a-date',
            'description' => str_repeat('a', 5001),
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['category_id', 'event_id', 'payment_method', 'spent_at', 'description']);

        $this->withToken($token)->postJson('/api/v1/expenses', array_merge($basePayload, [
            'event_id' => $cancelledEvent->id,
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['event_id']);

        $this->withToken($token)->postJson('/api/v1/expenses', array_merge($basePayload, [
            'currency_id' => $activeCurrency->id,
            'currency_code' => 'CDF',
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['currency_code']);

        $this->withToken($token)->postJson('/api/v1/expenses', array_merge($basePayload, [
            'spent_at' => '2026-11-28T00:00:00Z',
            'expense_date' => '2026-11-29',
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['expense_date']);

        $this->withToken($token)->postJson('/api/v1/expenses', array_merge($basePayload, [
            'description' => 'Description A',
            'notes' => 'Description B',
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['notes']);

        $this->withToken($token)->postJson('/api/v1/expenses', array_merge($basePayload, [
            'receipt_path' => 'receipts/fake.pdf',
            'reference' => 'EXP-FORCED',
            'status' => Expense::STATUS_CANCELLED,
            'recorded_by' => 999999,
        ]))
            ->assertStatus(422)
            ->assertJsonValidationErrors(['receipt_path', 'reference', 'status', 'recorded_by']);
    }

    public function test_authorized_user_can_update_expense_and_changes_are_audited(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $operations = $this->seededCategory('operations');
        $equipment = $this->seededCategory('equipment');
        $usd = $this->seededCurrency('USD');
        $cdf = $this->seededCurrency('CDF');
        $event = Event::factory()->create();

        $expense = Expense::factory()->create([
            'label' => 'Dépense initiale',
            'category_id' => $operations->id,
            'event_id' => $event->id,
            'currency_id' => $usd->id,
            'amount' => '50.00',
            'spent_at' => '2026-11-28 09:00:00',
            'payment_method' => Expense::PAYMENT_CASH,
            'description' => 'Description initiale',
            'recorded_by' => $user->id,
            'status' => Expense::STATUS_ACTIVE,
        ]);

        $originalReference = $expense->reference;

        $response = $this->withToken($token)
            ->putJson('/api/v1/expenses/'.$expense->id, [
                'label' => 'Dépense corrigée',
                'category_id' => $equipment->id,
                'event_id' => null,
                'amount' => '75.50',
                'currency_code' => 'cdf',
                'spent_at' => '2026-12-01T10:00:00Z',
                'payment_method' => Expense::PAYMENT_BANK_TRANSFER,
                'description' => 'Description corrigée',
            ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Dépense mise à jour avec succès.')
            ->assertJsonPath('data.label', 'Dépense corrigée')
            ->assertJsonPath('data.category_id', $equipment->id)
            ->assertJsonPath('data.event_id', null)
            ->assertJsonPath('data.amount', '75.50')
            ->assertJsonPath('data.currency_id', $cdf->id)
            ->assertJsonPath('data.payment_method', Expense::PAYMENT_BANK_TRANSFER)
            ->assertJsonPath('data.description', 'Description corrigée')
            ->assertJsonPath('data.recorded_by', $user->id)
            ->assertJsonPath('data.status', Expense::STATUS_ACTIVE)
            ->assertJsonPath('data.reference', $originalReference);

        $this->assertStringStartsWith('2026-12-01T10:00:00', (string) $response->json('data.spent_at'));

        $this->assertDatabaseHas('expenses', [
            'id' => $expense->id,
            'label' => 'Dépense corrigée',
            'category_id' => $equipment->id,
            'event_id' => null,
            'currency_id' => $cdf->id,
            'payment_method' => Expense::PAYMENT_BANK_TRANSFER,
            'recorded_by' => $user->id,
            'status' => Expense::STATUS_ACTIVE,
            'reference' => $originalReference,
        ]);

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $user->id,
            'action' => 'expense.updated',
            'subject_type' => Expense::class,
            'subject_id' => $expense->id,
        ]);
    }

    public function test_update_expense_validates_payload_and_protects_server_managed_fields(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $expense = Expense::factory()->create([
            'recorded_by' => $user->id,
            'status' => Expense::STATUS_ACTIVE,
            'amount' => '50.00',
        ]);

        $this->withToken($token)
            ->putJson('/api/v1/expenses/'.$expense->id, ['amount' => '0.00'])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['amount']);

        $this->withToken($token)
            ->putJson('/api/v1/expenses/'.$expense->id, ['amount' => '10.999'])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['amount']);

        $this->withToken($token)
            ->putJson('/api/v1/expenses/'.$expense->id, [
                'receipt_path' => 'receipts/fake.pdf',
                'reference' => 'EXP-FORCED',
                'status' => Expense::STATUS_CANCELLED,
                'recorded_by' => 999999,
                'cancelled_at' => '2026-12-01T00:00:00Z',
                'cancelled_by' => 999999,
                'cancellation_reason' => 'Forcée',
            ])
            ->assertStatus(422)
            ->assertJsonValidationErrors([
                'receipt_path',
                'reference',
                'status',
                'recorded_by',
                'cancelled_at',
                'cancelled_by',
                'cancellation_reason',
            ]);

        $this->assertDatabaseHas('expenses', [
            'id' => $expense->id,
            'reference' => $expense->reference,
            'recorded_by' => $user->id,
            'status' => Expense::STATUS_ACTIVE,
        ]);
    }

    public function test_authorized_user_can_cancel_expense_and_history_is_preserved(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $expense = Expense::factory()->create([
            'recorded_by' => $user->id,
            'status' => Expense::STATUS_ACTIVE,
        ]);

        $this->withToken($token)
            ->postJson('/api/v1/expenses/'.$expense->id.'/cancel')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['reason']);

        $response = $this->withToken($token)
            ->postJson('/api/v1/expenses/'.$expense->id.'/cancel', [
                'reason' => 'Dépense enregistrée par erreur.',
            ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Dépense annulée avec succès.')
            ->assertJsonPath('data.status', Expense::STATUS_CANCELLED)
            ->assertJsonPath('data.cancelled_by', $user->id)
            ->assertJsonPath('data.cancellation_reason', 'Dépense enregistrée par erreur.');

        $this->assertNotNull($response->json('data.cancelled_at'));

        $this->assertDatabaseHas('expenses', [
            'id' => $expense->id,
            'status' => Expense::STATUS_CANCELLED,
            'cancelled_by' => $user->id,
            'cancellation_reason' => 'Dépense enregistrée par erreur.',
        ]);

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $user->id,
            'action' => 'expense.cancelled',
            'subject_type' => Expense::class,
            'subject_id' => $expense->id,
        ]);

        $this->withToken($token)
            ->postJson('/api/v1/expenses/'.$expense->id.'/cancel', [
                'reason' => 'Deuxième annulation.',
            ])
            ->assertStatus(409)
            ->assertJsonPath('code', 'CONFLICT');

        $this->withToken($token)
            ->putJson('/api/v1/expenses/'.$expense->id, ['amount' => '10.00'])
            ->assertStatus(409)
            ->assertJsonPath('code', 'CONFLICT');
    }

    public function test_expense_amounts_keep_precision_and_currencies_are_never_mixed(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $category = $this->seededCategory('operations');
        $usd = $this->seededCurrency('USD');
        $cdf = $this->seededCurrency('CDF');

        $usdResponse = $this->withToken($token)->postJson('/api/v1/expenses', [
            'label' => 'Dépense USD',
            'category_id' => $category->id,
            'amount' => '1234567890123.45',
            'currency_code' => 'USD',
            'expense_date' => '2026-12-01',
            'payment_method' => Expense::PAYMENT_BANK_TRANSFER,
        ])->assertStatus(201);

        $this->assertSame('1234567890123.45', $usdResponse->json('data.amount'));
        $this->assertSame($usd->id, $usdResponse->json('data.currency_id'));
        $this->assertSame('USD', $usdResponse->json('data.currency.code'));

        $cdfResponse = $this->withToken($token)->postJson('/api/v1/expenses', [
            'label' => 'Dépense CDF',
            'category_id' => $category->id,
            'amount' => '500000.00',
            'currency_code' => 'CDF',
            'expense_date' => '2026-12-02',
            'payment_method' => Expense::PAYMENT_CASH,
        ])->assertStatus(201);

        $this->assertSame('500000.00', $cdfResponse->json('data.amount'));
        $this->assertSame($cdf->id, $cdfResponse->json('data.currency_id'));

        $this->withToken($token)
            ->getJson('/api/v1/expenses?currency_code=USD')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $usdResponse->json('data.id'));

        $this->withToken($token)
            ->getJson('/api/v1/expenses?currency_code=CDF')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $cdfResponse->json('data.id'));

        $references = [];
        for ($i = 0; $i < 3; $i++) {
            $response = $this->withToken($token)->postJson('/api/v1/expenses', [
                'label' => 'Dépense répétée',
                'category_id' => $category->id,
                'amount' => '10.00',
                'currency_code' => 'USD',
                'expense_date' => '2026-12-03',
                'payment_method' => Expense::PAYMENT_CASH,
            ])->assertStatus(201);

            $references[] = $response->json('data.reference');
        }

        $this->assertCount(3, array_unique($references));
        $this->assertSame(5, Expense::query()->count());
    }

    public function test_failed_creation_does_not_persist_expense_or_audit_log(): void
    {
        $user = $this->createUserWithRole('tresorier');
        $token = $user->createToken('mobile')->plainTextToken;

        $this->withToken($token)->postJson('/api/v1/expenses', [
            'label' => 'Dépense invalide',
            'category_id' => $this->seededCategory('operations')->id,
            'amount' => '0.00',
            'currency_code' => 'USD',
            'expense_date' => '2026-12-01',
            'payment_method' => Expense::PAYMENT_CASH,
        ])->assertStatus(422);

        $this->assertSame(0, Expense::query()->count());
        $this->assertSame(0, ActivityLog::query()->where('action', 'expense.created')->count());
    }

    public function test_tresorier_can_manage_expenses(): void
    {
        $tresorier = $this->createUserWithRole('tresorier');
        $token = $tresorier->createToken('mobile')->plainTextToken;

        $category = $this->seededCategory('operations');
        $currency = $this->seededCurrency('USD');
        $expense = Expense::factory()->create(['recorded_by' => $tresorier->id]);

        $this->withToken($token)->getJson('/api/v1/expenses')->assertOk();
        $this->withToken($token)->getJson('/api/v1/expenses/'.$expense->id)->assertOk();

        $this->withToken($token)->postJson('/api/v1/expenses', [
            'label' => 'Dépense trésorier',
            'category_id' => $category->id,
            'amount' => '10.00',
            'currency_code' => $currency->code,
            'expense_date' => '2026-12-01',
            'payment_method' => Expense::PAYMENT_CASH,
        ])->assertStatus(201);

        $this->withToken($token)
            ->putJson('/api/v1/expenses/'.$expense->id, ['amount' => '20.00'])
            ->assertOk();

        $this->withToken($token)
            ->postJson('/api/v1/expenses/'.$expense->id.'/cancel', ['reason' => 'Test'])
            ->assertOk();
    }

    public function test_secretaire_cannot_access_expense_endpoints(): void
    {
        $secretaire = $this->createUserWithRole('secretaire');
        $token = $secretaire->createToken('mobile')->plainTextToken;

        $expense = Expense::factory()->create();

        $this->assertFalse($secretaire->hasPermissionTo('expenses.view'));

        foreach ([
            ['GET', '/api/v1/expenses'],
            ['POST', '/api/v1/expenses'],
            ['GET', '/api/v1/expenses/'.$expense->id],
            ['PUT', '/api/v1/expenses/'.$expense->id],
            ['POST', '/api/v1/expenses/'.$expense->id.'/cancel'],
        ] as [$method, $uri]) {
            $this->withToken($token)
                ->json($method, $uri)
                ->assertStatus(403)
                ->assertJsonPath('code', 'FORBIDDEN');
        }
    }

    public function test_responsable_activites_can_view_but_not_modify_expenses(): void
    {
        $responsable = $this->createUserWithRole('responsable_activites');
        $token = $responsable->createToken('mobile')->plainTextToken;

        $category = $this->seededCategory('operations');
        $currency = $this->seededCurrency('USD');
        $expense = Expense::factory()->create();

        $this->withToken($token)->getJson('/api/v1/expenses')->assertOk();
        $this->withToken($token)->getJson('/api/v1/expenses/'.$expense->id)->assertOk();

        $this->withToken($token)
            ->postJson('/api/v1/expenses', [
                'label' => 'Dépense responsable',
                'category_id' => $category->id,
                'amount' => '10.00',
                'currency_code' => $currency->code,
                'expense_date' => '2026-12-01',
                'payment_method' => Expense::PAYMENT_CASH,
            ])
            ->assertStatus(403);

        $this->withToken($token)
            ->putJson('/api/v1/expenses/'.$expense->id, ['amount' => '20.00'])
            ->assertStatus(403);

        $this->withToken($token)
            ->postJson('/api/v1/expenses/'.$expense->id.'/cancel', ['reason' => 'Test'])
            ->assertStatus(403);
    }

    public function test_user_without_view_permission_cannot_list_or_view_expenses(): void
    {
        $this->seed();

        $expense = Expense::factory()->create();
        $noViewRole = Role::create(['name' => 'sans_acces_depenses', 'guard_name' => 'web']);
        $noAccessUser = User::factory()->create(['is_active' => true]);
        $noAccessUser->assignRole($noViewRole);
        $noAccessToken = $noAccessUser->createToken('mobile')->plainTextToken;

        $this->withToken($noAccessToken)
            ->getJson('/api/v1/expenses')
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');

        $this->withToken($noAccessToken)
            ->getJson('/api/v1/expenses/'.$expense->id)
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_unauthenticated_users_are_rejected_on_all_expense_endpoints(): void
    {
        $expense = Expense::factory()->create();

        $endpoints = [
            ['GET', '/api/v1/expenses'],
            ['POST', '/api/v1/expenses'],
            ['GET', '/api/v1/expenses/'.$expense->id],
            ['PUT', '/api/v1/expenses/'.$expense->id],
            ['POST', '/api/v1/expenses/'.$expense->id.'/cancel'],
        ];

        foreach ($endpoints as [$method, $uri]) {
            $this->json($method, $uri)
                ->assertStatus(401)
                ->assertJsonPath('code', 'UNAUTHENTICATED');
        }
    }

    public function test_inactive_users_are_rejected_on_all_expense_endpoints(): void
    {
        $inactive = $this->createUserWithRole('admin_paroisse', active: false);
        $inactiveToken = $inactive->createToken('mobile')->plainTextToken;
        $expense = Expense::factory()->create();

        $endpoints = [
            ['GET', '/api/v1/expenses'],
            ['POST', '/api/v1/expenses'],
            ['GET', '/api/v1/expenses/'.$expense->id],
            ['PUT', '/api/v1/expenses/'.$expense->id],
            ['POST', '/api/v1/expenses/'.$expense->id.'/cancel'],
        ];

        foreach ($endpoints as [$method, $uri]) {
            $this->withToken($inactiveToken)
                ->json($method, $uri)
                ->assertStatus(403)
                ->assertJsonPath('code', 'ACCOUNT_INACTIVE');
        }
    }
}
