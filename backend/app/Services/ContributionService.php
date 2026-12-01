<?php

namespace App\Services;

use App\Models\ActivityLog;
use App\Models\Contribution;
use App\Models\Currency;
use App\Models\User;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;

final class ContributionService
{
    /**
     * Relations exposées par les ressources, chargées en amont pour éviter les requêtes N+1.
     *
     * @var list<string>
     */
    private const EAGER_RELATIONS = [
        'member:id,member_number,last_name,post_name,first_name,status',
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
     * Liste paginée des contributions avec recherche, filtres et tri.
     *
     * Les contributions annulées sont incluses par défaut ; le filtre `status`
     * permet de les isoler. Aucun total n'est calculé ici afin de ne jamais
     * mélanger les devises.
     *
     * @param  array<string, mixed>  $filters
     */
    public function list(array $filters): LengthAwarePaginator
    {
        $sortBy = $filters['sort_by'] ?? 'contributed_at';
        $sortOrder = $filters['sort_order'] ?? 'desc';
        $perPage = (int) ($filters['per_page'] ?? 15);

        $query = Contribution::query()->with(self::EAGER_RELATIONS);

        if (! empty($filters['status'])) {
            $query->where('status', $filters['status']);
        }

        if (! empty($filters['category_id'])) {
            $query->where('category_id', (int) $filters['category_id']);
        }

        if (! empty($filters['member_id'])) {
            $query->where('member_id', (int) $filters['member_id']);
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
            $query->where('contributed_at', '>=', $this->parseDateBoundary((string) $filters['start_date'], startOfDay: true));
        }

        if (! empty($filters['end_date'])) {
            $query->where('contributed_at', '<=', $this->parseDateBoundary((string) $filters['end_date'], startOfDay: false));
        }

        if (! empty($filters['search'])) {
            $search = trim((string) $filters['search']);
            $like = '%'.$search.'%';

            $query->where(function (Builder $searchQuery) use ($like): void {
                $searchQuery->where('reference', 'like', $like)
                    ->orWhereHas('member', function (Builder $memberQuery) use ($like): void {
                        $memberQuery->where('member_number', 'like', $like)
                            ->orWhere('last_name', 'like', $like)
                            ->orWhere('post_name', 'like', $like)
                            ->orWhere('first_name', 'like', $like);
                    });
            });
        }

        $tieBreakerOrder = $sortOrder === 'desc' ? 'desc' : 'asc';
        $query->orderBy($sortBy, $sortOrder)->orderBy('id', $tieBreakerOrder);

        return $query->paginate($perPage);
    }

    /**
     * Enregistre une contribution et journalise l'opération.
     *
     * Le montant est conservé tel que validé (chaîne décimale) : aucun calcul
     * flottant ni conversion de devise n'est effectué par le service.
     *
     * @param  array<string, mixed>  $data
     */
    public function create(array $data, User $actor, ?string $ipAddress = null): Contribution
    {
        return DB::transaction(function () use ($data, $actor, $ipAddress): Contribution {
            $contributedAt = $this->resolveContributedAt($data);

            $contribution = Contribution::query()->create([
                'reference' => $this->temporaryReference(),
                'member_id' => $data['member_id'] ?? null,
                'category_id' => $data['category_id'],
                'event_id' => $data['event_id'] ?? null,
                'currency_id' => $this->resolveCurrencyId($data),
                'amount' => $data['amount'],
                'contributed_at' => $contributedAt,
                'payment_method' => $data['payment_method'],
                'notes' => $data['notes'] ?? null,
                'recorded_by' => $actor->id,
                'status' => Contribution::STATUS_ACTIVE,
                'cancelled_at' => null,
                'cancelled_by' => null,
                'cancellation_reason' => null,
            ]);

            $contribution->reference = $this->generateReference($contribution->id, $contributedAt);
            $contribution->save();

            $this->recordActivity(
                actor: $actor,
                action: 'contribution.created',
                contribution: $contribution,
                after: $this->serializeAttributes($contribution),
                ipAddress: $ipAddress,
            );

            return $contribution->load(self::EAGER_RELATIONS);
        });
    }

    /**
     * Met à jour une contribution active et journalise les changements.
     *
     * @param  array<string, mixed>  $data
     */
    public function update(Contribution $contribution, array $data, User $actor, ?string $ipAddress = null): Contribution
    {
        return DB::transaction(function () use ($contribution, $data, $actor, $ipAddress): Contribution {
            $lockedContribution = Contribution::query()->lockForUpdate()->findOrFail($contribution->id);

            if ($lockedContribution->status === Contribution::STATUS_CANCELLED) {
                throw new ConflictHttpException('Une contribution annulée ne peut pas être modifiée.');
            }

            $payload = $this->normalizeUpdatePayload($data);

            $before = [];
            foreach (array_keys($payload) as $key) {
                $before[$key] = $this->serializeAttributeForLog($lockedContribution->getAttribute($key));
            }

            $lockedContribution->fill($payload);

            if ($lockedContribution->isDirty()) {
                $dirtyKeys = array_keys($lockedContribution->getDirty());

                $after = [];
                foreach ($dirtyKeys as $key) {
                    $after[$key] = $this->serializeAttributeForLog($lockedContribution->getAttribute($key));
                }

                $lockedContribution->save();

                $this->recordActivity(
                    actor: $actor,
                    action: 'contribution.updated',
                    contribution: $lockedContribution,
                    before: array_intersect_key($before, array_flip($dirtyKeys)),
                    after: $after,
                    ipAddress: $ipAddress,
                );
            }

            return $lockedContribution->load(self::EAGER_RELATIONS);
        });
    }

    /**
     * Annule une contribution sans suppression physique et conserve l'historique.
     */
    public function cancel(Contribution $contribution, User $actor, string $reason, ?string $ipAddress = null): Contribution
    {
        return DB::transaction(function () use ($contribution, $actor, $reason, $ipAddress): Contribution {
            $lockedContribution = Contribution::query()->lockForUpdate()->findOrFail($contribution->id);

            if ($lockedContribution->status === Contribution::STATUS_CANCELLED) {
                throw new ConflictHttpException('Cette contribution est déjà annulée.');
            }

            $before = [
                'status' => $lockedContribution->status,
            ];

            $lockedContribution->forceFill([
                'status' => Contribution::STATUS_CANCELLED,
                'cancelled_at' => now(),
                'cancelled_by' => $actor->id,
                'cancellation_reason' => $reason,
            ])->save();

            $this->recordActivity(
                actor: $actor,
                action: 'contribution.cancelled',
                contribution: $lockedContribution,
                before: $before,
                after: [
                    'status' => $lockedContribution->status,
                    'cancelled_at' => $lockedContribution->cancelled_at?->toIso8601String(),
                    'cancelled_by' => $lockedContribution->cancelled_by,
                    'cancellation_reason' => $lockedContribution->cancellation_reason,
                ],
                metadata: ['reason' => $reason],
                ipAddress: $ipAddress,
            );

            return $lockedContribution->load(self::EAGER_RELATIONS);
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
    private function resolveContributedAt(array $data): Carbon
    {
        if (! empty($data['contributed_at'])) {
            return Carbon::parse((string) $data['contributed_at'])->utc();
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

        unset($data['currency_code'], $data['contribution_date']);

        if (array_key_exists('contributed_at', $data) && $data['contributed_at'] !== null) {
            $data['contributed_at'] = Carbon::parse((string) $data['contributed_at'])->utc();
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
     * Génère une référence unique au format CON-YYYYMM-000001.
     */
    private function generateReference(int $id, Carbon $contributedAt): string
    {
        return sprintf('CON-%s-%06d', $contributedAt->format('Ym'), $id);
    }

    private function temporaryReference(): string
    {
        do {
            $candidate = 'TMP-'.bin2hex(random_bytes(8));
        } while (Contribution::query()->where('reference', $candidate)->exists());

        return $candidate;
    }

    /**
     * @return array<string, mixed>
     */
    private function serializeAttributes(Contribution $contribution): array
    {
        return [
            'reference' => $contribution->reference,
            'member_id' => $contribution->member_id,
            'category_id' => $contribution->category_id,
            'event_id' => $contribution->event_id,
            'currency_id' => $contribution->currency_id,
            'amount' => (string) $contribution->amount,
            'contributed_at' => $contribution->contributed_at?->toIso8601String(),
            'payment_method' => $contribution->payment_method,
            'notes' => $contribution->notes,
            'recorded_by' => $contribution->recorded_by,
            'status' => $contribution->status,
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
        Contribution $contribution,
        ?array $before = null,
        ?array $after = null,
        ?array $metadata = null,
        ?string $ipAddress = null,
    ): void {
        ActivityLog::query()->create([
            'user_id' => $actor->id,
            'action' => $action,
            'subject_type' => Contribution::class,
            'subject_id' => $contribution->id,
            'before' => $before,
            'after' => $after,
            'metadata' => $metadata,
            'ip_address' => $ipAddress,
        ]);
    }
}
