<?php

namespace App\Services;

use App\Models\ActivityLog;
use App\Models\Currency;
use App\Models\Expense;
use App\Models\User;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;

final class ExpenseService
{
    /**
     * Relations exposées par les ressources, chargées en amont pour éviter les requêtes N+1.
     *
     * @var list<string>
     */
    private const EAGER_RELATIONS = [
        'category:id,name,slug',
        'event:id,title,status',
        'currency:id,code,name,symbol',
        'recordedBy:id,name',
        'cancelledBy:id,name',
    ];

    /**
     * @return list<string>
     */
    public static function eagerRelations(): array
    {
        return self::EAGER_RELATIONS;
    }

    /**
     * Liste paginée des dépenses avec recherche, filtres et tri.
     *
     * Les dépenses annulées sont incluses par défaut ; le filtre `status`
     * permet de les isoler. Aucun total n'est calculé ici afin de ne jamais
     * mélanger les devises.
     *
     * @param  array<string, mixed>  $filters
     */
    public function list(array $filters): LengthAwarePaginator
    {
        $sortBy = $filters['sort_by'] ?? 'spent_at';
        $sortOrder = $filters['sort_order'] ?? 'desc';
        $perPage = (int) ($filters['per_page'] ?? 15);

        $query = Expense::query()->with(self::EAGER_RELATIONS);

        if (! empty($filters['status'])) {
            $query->where('status', $filters['status']);
        }

        if (! empty($filters['category_id'])) {
            $query->where('category_id', (int) $filters['category_id']);
        }

        if (! empty($filters['event_id'])) {
            $query->where('event_id', (int) $filters['event_id']);
        }

        if (! empty($filters['payment_method'])) {
            $query->where('payment_method', $filters['payment_method']);
        }

        if (! empty($filters['currency_code'])) {
            $currencyCode = strtoupper((string) $filters['currency_code']);
            $query->whereHas('currency', function (Builder $currencyQuery) use ($currencyCode): void {
                $currencyQuery->where('code', $currencyCode);
            });
        }

        if (! empty($filters['start_date'])) {
            $query->where('spent_at', '>=', $this->parseDateBoundary((string) $filters['start_date'], startOfDay: true));
        }

        if (! empty($filters['end_date'])) {
            $query->where('spent_at', '<=', $this->parseDateBoundary((string) $filters['end_date'], startOfDay: false));
        }

        if (! empty($filters['search'])) {
            $search = trim((string) $filters['search']);
            $like = '%'.$search.'%';

            $query->where(function (Builder $searchQuery) use ($like): void {
                $searchQuery->where('reference', 'like', $like)
                    ->orWhere('label', 'like', $like)
                    ->orWhere('description', 'like', $like)
                    ->orWhereHas('event', function (Builder $eventQuery) use ($like): void {
                        $eventQuery->where('title', 'like', $like);
                    });
            });
        }

        $tieBreakerOrder = $sortOrder === 'desc' ? 'desc' : 'asc';
        $query->orderBy($sortBy, $sortOrder)->orderBy('id', $tieBreakerOrder);

        return $query->paginate($perPage);
    }

    /**
     * Enregistre une dépense et journalise l'opération.
     *
     * Le montant est conservé tel que validé (chaîne décimale) : aucun calcul
     * flottant ni conversion de devise n'est effectué par le service.
     *
     * @param  array<string, mixed>  $data
     */
    public function create(array $data, User $actor, ?string $ipAddress = null): Expense
    {
        return DB::transaction(function () use ($data, $actor, $ipAddress): Expense {
            $spentAt = $this->resolveSpentAt($data);

            $expense = Expense::query()->create([
                'reference' => $this->temporaryReference(),
                'label' => $data['label'],
                'category_id' => $data['category_id'],
                'event_id' => $data['event_id'] ?? null,
                'currency_id' => $this->resolveCurrencyId($data),
                'amount' => $data['amount'],
                'spent_at' => $spentAt,
                'payment_method' => $data['payment_method'],
                'description' => $data['description'] ?? null,
                'receipt_path' => null,
                'recorded_by' => $actor->id,
                'status' => Expense::STATUS_ACTIVE,
                'cancelled_at' => null,
                'cancelled_by' => null,
                'cancellation_reason' => null,
            ]);

            $expense->reference = $this->generateReference($expense->id, $spentAt);
            $expense->save();

            $this->recordActivity(
                actor: $actor,
                action: 'expense.created',
                expense: $expense,
                after: $this->serializeAttributes($expense),
                ipAddress: $ipAddress,
            );

            return $expense->load(self::EAGER_RELATIONS);
        });
    }

    /**
     * Met à jour une dépense active et journalise les changements.
     *
     * @param  array<string, mixed>  $data
     */
    public function update(Expense $expense, array $data, User $actor, ?string $ipAddress = null): Expense
    {
        return DB::transaction(function () use ($expense, $data, $actor, $ipAddress): Expense {
            $lockedExpense = Expense::query()->lockForUpdate()->findOrFail($expense->id);

            if ($lockedExpense->status === Expense::STATUS_CANCELLED) {
                throw new ConflictHttpException('Une dépense annulée ne peut pas être modifiée.');
            }

            $payload = $this->normalizeUpdatePayload($data);

            $before = [];
            foreach (array_keys($payload) as $key) {
                $before[$key] = $this->serializeAttributeForLog($lockedExpense->getAttribute($key));
            }

            $lockedExpense->fill($payload);

            if ($lockedExpense->isDirty()) {
                $dirtyKeys = array_keys($lockedExpense->getDirty());

                $after = [];
                foreach ($dirtyKeys as $key) {
                    $after[$key] = $this->serializeAttributeForLog($lockedExpense->getAttribute($key));
                }

                $lockedExpense->save();

                $this->recordActivity(
                    actor: $actor,
                    action: 'expense.updated',
                    expense: $lockedExpense,
                    before: array_intersect_key($before, array_flip($dirtyKeys)),
                    after: $after,
                    ipAddress: $ipAddress,
                );
            }

            return $lockedExpense->load(self::EAGER_RELATIONS);
        });
    }

    /**
     * Annule une dépense sans suppression physique et conserve l'historique.
     */
    public function cancel(Expense $expense, User $actor, string $reason, ?string $ipAddress = null): Expense
    {
        return DB::transaction(function () use ($expense, $actor, $reason, $ipAddress): Expense {
            $lockedExpense = Expense::query()->lockForUpdate()->findOrFail($expense->id);

            if ($lockedExpense->status === Expense::STATUS_CANCELLED) {
                throw new ConflictHttpException('Cette dépense est déjà annulée.');
            }

            $before = [
                'status' => $lockedExpense->status,
            ];

            $lockedExpense->forceFill([
                'status' => Expense::STATUS_CANCELLED,
                'cancelled_at' => now(),
                'cancelled_by' => $actor->id,
                'cancellation_reason' => $reason,
            ])->save();

            $this->recordActivity(
                actor: $actor,
                action: 'expense.cancelled',
                expense: $lockedExpense,
                before: $before,
                after: [
                    'status' => $lockedExpense->status,
                    'cancelled_at' => $lockedExpense->cancelled_at?->toIso8601String(),
                    'cancelled_by' => $lockedExpense->cancelled_by,
                    'cancellation_reason' => $lockedExpense->cancellation_reason,
                ],
                metadata: ['reason' => $reason],
                ipAddress: $ipAddress,
            );

            return $lockedExpense->load(self::EAGER_RELATIONS);
        });
    }

    /**
     * @param  array<string, mixed>  $data
     */
    private function resolveCurrencyId(array $data): int
    {
        if (! empty($data['currency_id'])) {
            return (int) $data['currency_id'];
        }

        $currency = Currency::query()
            ->where('code', strtoupper((string) ($data['currency_code'] ?? '')))
            ->firstOrFail();

        return $currency->id;
    }

    /**
     * @param  array<string, mixed>  $data
     */
    private function resolveSpentAt(array $data): Carbon
    {
        if (! empty($data['spent_at'])) {
            return Carbon::parse((string) $data['spent_at'])->utc();
        }

        return now()->utc();
    }

    /**
     * @param  array<string, mixed>  $data
     * @return array<string, mixed>
     */
    private function normalizeUpdatePayload(array $data): array
    {
        if (array_key_exists('currency_code', $data) && ! array_key_exists('currency_id', $data)) {
            $data['currency_id'] = $this->resolveCurrencyId($data);
        }

        unset($data['currency_code'], $data['expense_date'], $data['notes']);

        if (array_key_exists('spent_at', $data) && $data['spent_at'] !== null) {
            $data['spent_at'] = Carbon::parse((string) $data['spent_at'])->utc();
        }

        return $data;
    }

    private function parseDateBoundary(string $value, bool $startOfDay): Carbon
    {
        $trimmed = trim($value);

        if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $trimmed) === 1) {
            $date = Carbon::createFromFormat('Y-m-d', $trimmed, 'UTC');

            return $startOfDay ? $date->startOfDay() : $date->endOfDay();
        }

        return Carbon::parse($trimmed)->utc();
    }

    /**
     * Génère une référence unique au format EXP-YYYYMM-000001.
     */
    private function generateReference(int $id, Carbon $spentAt): string
    {
        return sprintf('EXP-%s-%06d', $spentAt->format('Ym'), $id);
    }

    private function temporaryReference(): string
    {
        do {
            $candidate = 'TMP-'.bin2hex(random_bytes(8));
        } while (Expense::query()->where('reference', $candidate)->exists());

        return $candidate;
    }

    /**
     * @return array<string, mixed>
     */
    private function serializeAttributes(Expense $expense): array
    {
        return [
            'reference' => $expense->reference,
            'label' => $expense->label,
            'category_id' => $expense->category_id,
            'event_id' => $expense->event_id,
            'currency_id' => $expense->currency_id,
            'amount' => (string) $expense->amount,
            'spent_at' => $expense->spent_at?->toIso8601String(),
            'payment_method' => $expense->payment_method,
            'description' => $expense->description,
            'receipt_path' => $expense->receipt_path,
            'recorded_by' => $expense->recorded_by,
            'status' => $expense->status,
        ];
    }

    private function serializeAttributeForLog(mixed $value): mixed
    {
        if ($value instanceof \DateTimeInterface) {
            return Carbon::instance($value)->utc()->toIso8601String();
        }

        return $value;
    }

    /**
     * @param  array<string, mixed>|null  $before
     * @param  array<string, mixed>|null  $after
     * @param  array<string, mixed>|null  $metadata
     */
    private function recordActivity(
        User $actor,
        string $action,
        Expense $expense,
        ?array $before = null,
        ?array $after = null,
        ?array $metadata = null,
        ?string $ipAddress = null,
    ): void {
        ActivityLog::query()->create([
            'user_id' => $actor->id,
            'action' => $action,
            'subject_type' => Expense::class,
            'subject_id' => $expense->id,
            'before' => $before,
            'after' => $after,
            'metadata' => $metadata,
            'ip_address' => $ipAddress,
        ]);
    }
}
