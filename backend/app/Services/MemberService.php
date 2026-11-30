<?php

namespace App\Services;

use App\Models\ActivityLog;
use App\Models\Member;
use App\Models\User;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;

final class MemberService
{
    /**
     * Liste paginée des fidèles avec recherche, filtres et tri.
     *
     * @param  array<string, mixed>  $filters
     */
    public function list(array $filters): LengthAwarePaginator
    {
        $status = $filters['status'] ?? Member::STATUS_ACTIVE;
        $sortBy = $filters['sort_by'] ?? 'last_name';
        $sortOrder = $filters['sort_order'] ?? 'asc';
        $perPage = (int) ($filters['per_page'] ?? 15);

        $query = Member::query()
            ->with(['archivedBy:id,name', 'memberGroups:id,name'])
            ->where('status', $status);

        if (!empty($filters['gender'])) {
            $query->where('gender', $filters['gender']);
        }

        if (!empty($filters['group_id'])) {
            $groupId = (int) $filters['group_id'];
            $query->whereHas('memberGroups', function (Builder $groupQuery) use ($groupId): void {
                $groupQuery->where('member_groups.id', $groupId);
            });
        }

        if (!empty($filters['search'])) {
            $search = trim((string) $filters['search']);
            $like = '%' . $search . '%';

            $query->where(function (Builder $searchQuery) use ($like): void {
                $searchQuery->where('member_number', 'like', $like)
                    ->orWhere('last_name', 'like', $like)
                    ->orWhere('post_name', 'like', $like)
                    ->orWhere('first_name', 'like', $like)
                    ->orWhere('phone', 'like', $like)
                    ->orWhere('email', 'like', $like);
            });
        }

        $query->orderBy($sortBy, $sortOrder)->orderBy('id', 'asc');

        return $query->paginate($perPage);
    }

    /**
     * Crée un nouveau fidèle avec génération atomique du numéro de membre.
     *
     * @param  array<string, mixed>  $data
     */
    public function create(array $data, User $actor, ?string $ipAddress = null): Member
    {
        return DB::transaction(function () use ($data, $actor, $ipAddress): Member {
            $member = Member::query()->create([
                'member_number' => 'TMP-' . substr(bin2hex(random_bytes(8)), 0, 15),
                'last_name' => $data['last_name'],
                'post_name' => $data['post_name'] ?? null,
                'first_name' => $data['first_name'],
                'phone' => $data['phone'] ?? null,
                'email' => $data['email'] ?? null,
                'gender' => $data['gender'] ?? null,
                'birth_date' => $data['birth_date'] ?? null,
                'address' => $data['address'] ?? null,
                'registration_date' => $data['registration_date'] ?? now()->toDateString(),
                'notes' => $data['notes'] ?? null,
                'status' => Member::STATUS_ACTIVE,
                'archived_at' => null,
                'archived_by' => null,
            ]);

            $member->member_number = $this->generateUniqueMemberNumber($member->id);
            $member->save();

            $this->recordActivity(
                actor: $actor,
                action: 'member.created',
                member: $member,
                after: [
                    'member_number' => $member->member_number,
                    'status' => $member->status,
                ],
                ipAddress: $ipAddress,
            );

            return $member->load(['archivedBy:id,name', 'memberGroups:id,name']);
        });
    }

    /**
     * Met à jour les informations autorisées d'un fidèle.
     *
     * @param  array<string, mixed>  $data
     */
    public function update(Member $member, array $data, User $actor, ?string $ipAddress = null): Member
    {
        return DB::transaction(function () use ($member, $data, $actor, $ipAddress): Member {
            $lockedMember = Member::query()->lockForUpdate()->findOrFail($member->id);
            $before = [];

            foreach (array_keys($data) as $key) {
                $before[$key] = $lockedMember->getAttribute($key);
            }

            $lockedMember->fill($data);

            if ($lockedMember->isDirty()) {
                $dirtyKeys = array_keys($lockedMember->getDirty());
                $after = [];

                foreach ($dirtyKeys as $key) {
                    $after[$key] = $lockedMember->getAttribute($key);
                }

                $lockedMember->save();

                $this->recordActivity(
                    actor: $actor,
                    action: 'member.updated',
                    member: $lockedMember,
                    before: array_intersect_key($before, array_flip($dirtyKeys)),
                    after: $after,
                    ipAddress: $ipAddress,
                );
            }

            return $lockedMember->load(['archivedBy:id,name', 'memberGroups:id,name']);
        });
    }

    /**
     * Archive un fidèle sans suppression physique.
     */
    public function archive(Member $member, User $actor, ?string $reason = null, ?string $ipAddress = null): Member
    {
        return DB::transaction(function () use ($member, $actor, $reason, $ipAddress): Member {
            $lockedMember = Member::query()->lockForUpdate()->findOrFail($member->id);

            if ($lockedMember->status === Member::STATUS_ARCHIVED) {
                throw new ConflictHttpException('Ce fidèle est déjà archivé.');
            }

            $before = [
                'status' => $lockedMember->status,
                'archived_at' => $lockedMember->archived_at?->toIso8601String(),
                'archived_by' => $lockedMember->archived_by,
            ];

            $lockedMember->forceFill([
                'status' => Member::STATUS_ARCHIVED,
                'archived_at' => now(),
                'archived_by' => $actor->id,
            ])->save();

            $this->recordActivity(
                actor: $actor,
                action: 'member.archived',
                member: $lockedMember,
                before: $before,
                after: [
                    'status' => $lockedMember->status,
                    'archived_at' => $lockedMember->archived_at?->toIso8601String(),
                    'archived_by' => $lockedMember->archived_by,
                ],
                metadata: $reason !== null ? ['reason' => $reason] : null,
                ipAddress: $ipAddress,
            );

            return $lockedMember->load(['archivedBy:id,name', 'memberGroups:id,name']);
        });
    }

    /**
     * Restaure un fidèle précédemment archivé.
     */
    public function restore(Member $member, User $actor, ?string $ipAddress = null): Member
    {
        return DB::transaction(function () use ($member, $actor, $ipAddress): Member {
            $lockedMember = Member::query()->lockForUpdate()->findOrFail($member->id);

            if ($lockedMember->status !== Member::STATUS_ARCHIVED) {
                throw new ConflictHttpException('Ce fidèle n\'est pas archivé.');
            }

            $before = [
                'status' => $lockedMember->status,
                'archived_at' => $lockedMember->archived_at?->toIso8601String(),
                'archived_by' => $lockedMember->archived_by,
            ];

            $lockedMember->forceFill([
                'status' => Member::STATUS_ACTIVE,
                'archived_at' => null,
                'archived_by' => null,
            ])->save();

            $this->recordActivity(
                actor: $actor,
                action: 'member.restored',
                member: $lockedMember,
                before: $before,
                after: [
                    'status' => $lockedMember->status,
                    'archived_at' => null,
                    'archived_by' => null,
                ],
                ipAddress: $ipAddress,
            );

            return $lockedMember->load(['archivedBy:id,name', 'memberGroups:id,name']);
        });
    }

    /**
     * Génère un numéro de membre unique au format proposé MEM-000001.
     */
    private function generateUniqueMemberNumber(int $seedId): string
    {
        $sequence = $seedId;

        do {
            $candidate = sprintf('MEM-%06d', $sequence);
            $exists = Member::query()->where('member_number', $candidate)->exists();
            $sequence++;
        } while ($exists);

        return $candidate;
    }

    /**
     * @param  array<string, mixed>|null  $before
     * @param  array<string, mixed>|null  $after
     * @param  array<string, mixed>|null  $metadata
     */
    private function recordActivity(
        User $actor,
        string $action,
        Member $member,
        ?array $before = null,
        ?array $after = null,
        ?array $metadata = null,
        ?string $ipAddress = null,
    ): void {
        ActivityLog::query()->create([
            'user_id' => $actor->id,
            'action' => $action,
            'subject_type' => Member::class,
            'subject_id' => $member->id,
            'before' => $before,
            'after' => $after,
            'metadata' => $metadata,
            'ip_address' => $ipAddress,
        ]);
    }
}

