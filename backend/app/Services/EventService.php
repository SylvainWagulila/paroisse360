<?php

namespace App\Services;

use App\Models\ActivityLog;
use App\Models\Currency;
use App\Models\Event;
use App\Models\User;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;

final class EventService
{
    /**
     * Liste paginée des événements avec recherche, filtres et tri.
     *
     * @param  array<string, mixed>  $filters
     */
    public function list(array $filters): LengthAwarePaginator
    {
        $sortBy = $filters['sort_by'] ?? 'starts_at';
        $sortOrder = $filters['sort_order'] ?? 'desc';
        $perPage = (int) ($filters['per_page'] ?? 15);

        $query = Event::query()
            ->with(['manager:id,name', 'targetCurrency:id,code,name,symbol']);

        if (! empty($filters['status'])) {
            $query->where('status', $filters['status']);
        }

        if (! empty($filters['type'])) {
            $query->where('type', $filters['type']);
        }

        if (! empty($filters['manager_id'])) {
            $query->where('manager_id', (int) $filters['manager_id']);
        }

        if (! empty($filters['start_date'])) {
            $query->where('starts_at', '>=', $this->parseDateBoundary((string) $filters['start_date'], startOfDay: true));
        }

        if (! empty($filters['end_date'])) {
            $query->where('starts_at', '<=', $this->parseDateBoundary((string) $filters['end_date'], startOfDay: false));
        }

        if (! empty($filters['search'])) {
            $search = trim((string) $filters['search']);
            $like = '%'.$search.'%';

            $query->where(function (Builder $searchQuery) use ($like): void {
                $searchQuery->where('title', 'like', $like)
                    ->orWhere('location', 'like', $like);
            });
        }

        $tieBreakerOrder = $sortOrder === 'desc' ? 'desc' : 'asc';
        $query->orderBy($sortBy, $sortOrder)->orderBy('id', $tieBreakerOrder);

        return $query->paginate($perPage);
    }

    /**
     * Crée un nouvel événement et journalise l'opération.
     *
     * @param  array<string, mixed>  $data
     */
    public function create(array $data, User $actor, ?string $ipAddress = null): Event
    {
        return DB::transaction(function () use ($data, $actor, $ipAddress): Event {
            $targetCurrencyId = $this->resolveTargetCurrencyId($data);

            $event = Event::query()->create([
                'title' => $data['title'],
                'description' => $data['description'] ?? null,
                'type' => $data['type'] ?? null,
                'starts_at' => Carbon::parse((string) $data['starts_at'])->utc(),
                'ends_at' => ! empty($data['ends_at']) ? Carbon::parse((string) $data['ends_at'])->utc() : null,
                'location' => $data['location'] ?? null,
                'manager_id' => $data['manager_id'] ?? null,
                'status' => $data['status'] ?? Event::STATUS_PLANNED,
                'collection_target' => $data['collection_target'] ?? null,
                'target_currency_id' => $targetCurrencyId,
            ]);

            $this->recordActivity(
                actor: $actor,
                action: 'event.created',
                event: $event,
                after: [
                    'title' => $event->title,
                    'type' => $event->type,
                    'starts_at' => $event->starts_at?->toIso8601String(),
                    'ends_at' => $event->ends_at?->toIso8601String(),
                    'manager_id' => $event->manager_id,
                    'status' => $event->status,
                    'collection_target' => $event->collection_target !== null ? (string) $event->collection_target : null,
                    'target_currency_id' => $event->target_currency_id,
                ],
                ipAddress: $ipAddress,
            );

            return $event->load(['manager:id,name', 'targetCurrency:id,code,name,symbol']);
        });
    }

    /**
     * Met à jour un événement non annulé et journalise les changements.
     *
     * @param  array<string, mixed>  $data
     */
    public function update(Event $event, array $data, User $actor, ?string $ipAddress = null): Event
    {
        return DB::transaction(function () use ($event, $data, $actor, $ipAddress): Event {
            $lockedEvent = Event::query()->lockForUpdate()->findOrFail($event->id);

            if ($lockedEvent->status === Event::STATUS_CANCELLED) {
                throw new ConflictHttpException('Un événement annulé ne peut pas être modifié.');
            }

            $payload = $this->normalizeUpdatePayload($data);

            $before = [];
            foreach (array_keys($payload) as $key) {
                $before[$key] = $this->serializeAttributeForLog($lockedEvent->getAttribute($key));
            }

            $lockedEvent->fill($payload);

            if ($lockedEvent->isDirty()) {
                $dirtyKeys = array_keys($lockedEvent->getDirty());
                $after = [];

                foreach ($dirtyKeys as $key) {
                    $after[$key] = $this->serializeAttributeForLog($lockedEvent->getAttribute($key));
                }

                $lockedEvent->save();

                $this->recordActivity(
                    actor: $actor,
                    action: 'event.updated',
                    event: $lockedEvent,
                    before: array_intersect_key($before, array_flip($dirtyKeys)),
                    after: $after,
                    ipAddress: $ipAddress,
                );
            }

            return $lockedEvent->load(['manager:id,name', 'targetCurrency:id,code,name,symbol']);
        });
    }

    /**
     * Annule un événement sans suppression physique.
     */
    public function cancel(Event $event, User $actor, ?string $reason = null, ?string $ipAddress = null): Event
    {
        return DB::transaction(function () use ($event, $actor, $reason, $ipAddress): Event {
            $lockedEvent = Event::query()->lockForUpdate()->findOrFail($event->id);

            if ($lockedEvent->status === Event::STATUS_CANCELLED) {
                throw new ConflictHttpException('Cet événement est déjà annulé.');
            }

            $before = [
                'status' => $lockedEvent->status,
            ];

            $lockedEvent->forceFill([
                'status' => Event::STATUS_CANCELLED,
            ])->save();

            $this->recordActivity(
                actor: $actor,
                action: 'event.cancelled',
                event: $lockedEvent,
                before: $before,
                after: [
                    'status' => $lockedEvent->status,
                ],
                metadata: $reason !== null ? ['reason' => $reason] : null,
                ipAddress: $ipAddress,
            );

            return $lockedEvent->load(['manager:id,name', 'targetCurrency:id,code,name,symbol']);
        });
    }

    /**
     * @param  array<string, mixed>  $data
     */
    private function resolveTargetCurrencyId(array $data): ?int
    {
        if (! empty($data['target_currency_id'])) {
            return (int) $data['target_currency_id'];
        }

        if (! empty($data['currency_code'])) {
            $currency = Currency::query()
                ->where('code', strtoupper((string) $data['currency_code']))
                ->first();

            return $currency?->id;
        }

        return null;
    }

    /**
     * @param  array<string, mixed>  $data
     * @return array<string, mixed>
     */
    private function normalizeUpdatePayload(array $data): array
    {
        $hasTargetCurrencyId = array_key_exists('target_currency_id', $data);
        $hasCurrencyCode = array_key_exists('currency_code', $data);

        if ($hasCurrencyCode && ! $hasTargetCurrencyId) {
            $data['target_currency_id'] = $this->resolveTargetCurrencyId($data);
        }

        unset($data['currency_code']);

        if (array_key_exists('collection_target', $data) && $data['collection_target'] === null && ! $hasTargetCurrencyId && ! $hasCurrencyCode) {
            $data['target_currency_id'] = null;
        }

        if (array_key_exists('starts_at', $data) && $data['starts_at'] !== null) {
            $data['starts_at'] = Carbon::parse((string) $data['starts_at'])->utc();
        }

        if (array_key_exists('ends_at', $data)) {
            $data['ends_at'] = $data['ends_at'] !== null
                ? Carbon::parse((string) $data['ends_at'])->utc()
                : null;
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
        Event $event,
        ?array $before = null,
        ?array $after = null,
        ?array $metadata = null,
        ?string $ipAddress = null,
    ): void {
        ActivityLog::query()->create([
            'user_id' => $actor->id,
            'action' => $action,
            'subject_type' => Event::class,
            'subject_id' => $event->id,
            'before' => $before,
            'after' => $after,
            'metadata' => $metadata,
            'ip_address' => $ipAddress,
        ]);
    }
}

