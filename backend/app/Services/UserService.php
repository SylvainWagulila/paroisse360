<?php

namespace App\Services;

use App\Exceptions\ApiBusinessException;
use App\Models\ActivityLog;
use App\Models\User;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Spatie\Permission\Models\Role;

final class UserService
{
    /**
     * Rôle d'administrateur paroissial protégé par la règle du dernier compte actif.
     */
    public const ADMIN_ROLE = 'admin_paroisse';

    /**
     * Relations exposées par UserResource, chargées en amont pour éviter les requêtes N+1.
     *
     * @var list<string>
     */
    private const EAGER_RELATIONS = [
        'roles:id,name',
        'roles.permissions:id,name',
        'permissions:id,name',
    ];

    /**
     * Liste paginée des utilisateurs avec recherche, filtres et tri.
     *
     * @param  array<string, mixed>  $filters
     */
    public function list(array $filters): LengthAwarePaginator
    {
        $sortBy = $filters['sort_by'] ?? 'name';
        $sortOrder = $filters['sort_order'] ?? 'asc';
        $perPage = (int) ($filters['per_page'] ?? 15);

        $query = User::query()->with(self::EAGER_RELATIONS);

        if (! empty($filters['role'])) {
            $role = (string) $filters['role'];
            $query->whereHas('roles', function (Builder $roleQuery) use ($role): void {
                $roleQuery->where('name', $role)->where('guard_name', 'web');
            });
        }

        if (array_key_exists('is_active', $filters) && $filters['is_active'] !== null) {
            $query->where('is_active', filter_var($filters['is_active'], FILTER_VALIDATE_BOOLEAN));
        }

        if (! empty($filters['search'])) {
            $search = trim((string) $filters['search']);
            $like = '%'.$search.'%';

            $query->where(function (Builder $searchQuery) use ($like): void {
                $searchQuery->where('name', 'like', $like)
                    ->orWhere('username', 'like', $like)
                    ->orWhere('email', 'like', $like)
                    ->orWhere('phone', 'like', $like);
            });
        }

        $query->orderBy($sortBy, $sortOrder)->orderBy('id', 'asc');

        return $query->paginate($perPage);
    }

    /**
     * Crée un compte utilisateur et lui attribue des rôles autorisés.
     *
     * @param  array<string, mixed>  $data
     */
    public function create(array $data, User $actor, ?string $ipAddress = null): User
    {
        return DB::transaction(function () use ($data, $actor, $ipAddress): User {
            $roles = $this->resolveAssignableRoles($data['roles'], $actor);

            $user = User::query()->create([
                'name' => $data['name'],
                'username' => $data['username'] ?? null,
                'email' => $data['email'],
                'phone' => $data['phone'] ?? null,
                'password' => $data['password'],
                'is_active' => (bool) ($data['is_active'] ?? true),
                'last_login_at' => null,
            ]);

            $user->syncRoles($roles->pluck('name')->all());

            $this->recordActivity(
                actor: $actor,
                action: 'user.created',
                user: $user,
                after: [
                    'email' => $user->email,
                    'username' => $user->username,
                    'is_active' => $user->is_active,
                    'roles' => $roles->pluck('name')->all(),
                ],
                ipAddress: $ipAddress,
            );

            return $user->load(self::EAGER_RELATIONS);
        });
    }

    /**
     * Met à jour les informations d'un compte sans toucher à ses rôles ni à son statut.
     *
     * @param  array<string, mixed>  $data
     */
    public function update(User $user, array $data, User $actor, ?string $ipAddress = null): User
    {
        return DB::transaction(function () use ($user, $data, $actor, $ipAddress): User {
            $lockedUser = User::query()->lockForUpdate()->findOrFail($user->id);

            $payload = [];

            foreach (['name', 'username', 'email', 'phone'] as $attribute) {
                if (array_key_exists($attribute, $data)) {
                    $payload[$attribute] = $data[$attribute];
                }
            }

            $passwordChanged = array_key_exists('password', $data) && $data['password'] !== null;

            if ($passwordChanged) {
                $payload['password'] = $data['password'];
            }

            $lockedUser->fill($payload);

            if ($lockedUser->isDirty()) {
                $before = [];
                $after = [];

                foreach (array_keys($lockedUser->getDirty()) as $attribute) {
                    // Le mot de passe (ou son hash) ne doit jamais être journalisé.
                    if ($attribute === 'password') {
                        continue;
                    }

                    $before[$attribute] = $lockedUser->getOriginal($attribute);
                    $after[$attribute] = $lockedUser->getAttribute($attribute);
                }

                $lockedUser->save();

                $this->recordActivity(
                    actor: $actor,
                    action: 'user.updated',
                    user: $lockedUser,
                    before: $before,
                    after: $after,
                    metadata: $passwordChanged ? ['password_changed' => true] : null,
                    ipAddress: $ipAddress,
                );
            }

            return $lockedUser->load(self::EAGER_RELATIONS);
        });
    }

    /**
     * Remplace les rôles d'un utilisateur.
     *
     * @param  array<int, string>  $roleNames
     */
    public function updateRoles(User $user, array $roleNames, User $actor, ?string $ipAddress = null): User
    {
        return DB::transaction(function () use ($user, $roleNames, $actor, $ipAddress): User {
            $lockedUser = User::query()->lockForUpdate()->findOrFail($user->id);

            if ($lockedUser->id === $actor->id) {
                throw new ApiBusinessException(
                    message: 'Vous ne pouvez pas modifier vos propres rôles.',
                    errorCode: 'SELF_ROLE_CHANGE_FORBIDDEN',
                    status: 403,
                );
            }

            $roles = $this->resolveAssignableRoles($roleNames, $actor);
            $newRoleNames = $roles->pluck('name')->sort()->values()->all();

            $this->ensureLastAdministratorIsPreserved($lockedUser, $newRoleNames);

            $before = $lockedUser->getRoleNames()->sort()->values()->all();

            if ($before === $newRoleNames) {
                return $lockedUser->load(self::EAGER_RELATIONS);
            }

            $lockedUser->syncRoles($newRoleNames);

            $this->recordActivity(
                actor: $actor,
                action: 'user.roles_updated',
                user: $lockedUser,
                before: ['roles' => $before],
                after: ['roles' => $newRoleNames],
                ipAddress: $ipAddress,
            );

            return $lockedUser->load(self::EAGER_RELATIONS);
        });
    }

    /**
     * Active ou désactive un compte utilisateur.
     */
    public function updateStatus(User $user, bool $isActive, User $actor, ?string $ipAddress = null): User
    {
        return DB::transaction(function () use ($user, $isActive, $actor, $ipAddress): User {
            $lockedUser = User::query()->lockForUpdate()->findOrFail($user->id);

            if ($lockedUser->is_active === $isActive) {
                return $lockedUser->load(self::EAGER_RELATIONS);
            }

            if (! $isActive) {
                $this->ensureLastAdministratorIsPreserved($lockedUser, []);
            }

            $lockedUser->forceFill(['is_active' => $isActive])->save();

            if (! $isActive) {
                // Un compte désactivé ne doit plus pouvoir utiliser ses sessions existantes.
                $lockedUser->tokens()->delete();
            }

            $this->recordActivity(
                actor: $actor,
                action: $isActive ? 'user.activated' : 'user.deactivated',
                user: $lockedUser,
                before: ['is_active' => ! $isActive],
                after: ['is_active' => $isActive],
                ipAddress: $ipAddress,
            );

            return $lockedUser->load(self::EAGER_RELATIONS);
        });
    }

    /**
     * Catalogue des rôles existants avec l'indicateur d'attribution autorisée.
     *
     * @return array<int, array{name: string, permissions: array<int, string>, assignable: bool}>
     */
    public function roleCatalog(User $actor): array
    {
        $actorPermissions = $this->permissionNames($actor);

        return Role::query()
            ->with('permissions:id,name')
            ->orderBy('name')
            ->get()
            ->map(fn (Role $role): array => [
                'name' => $role->name,
                'permissions' => $role->permissions->pluck('name')->sort()->values()->all(),
                'assignable' => $this->isAssignable($role, $actorPermissions),
            ])
            ->values()
            ->all();
    }

    /**
     * Résout les rôles demandés et vérifie qu'ils existent et sont attribuables par l'acteur.
     *
     * @param  array<int, string>  $roleNames
     * @return Collection<int, Role>
     */
    private function resolveAssignableRoles(array $roleNames, User $actor): Collection
    {
        $requestedNames = array_values(array_unique(array_map('strval', $roleNames)));

        $roles = Role::query()
            ->with('permissions:id,name')
            ->whereIn('name', $requestedNames)
            ->where('guard_name', 'web')
            ->get();

        $foundNames = $roles->pluck('name')->all();
        $missingNames = array_values(array_diff($requestedNames, $foundNames));

        if ($missingNames !== []) {
            throw new ApiBusinessException(
                message: 'Un ou plusieurs rôles sont introuvables.',
                errorCode: 'ROLE_NOT_FOUND',
                status: 422,
                errors: ['roles' => ['Les rôles suivants sont introuvables : '.implode(', ', $missingNames).'.']],
            );
        }

        $actorPermissions = $this->permissionNames($actor);

        foreach ($roles as $role) {
            if (! $this->isAssignable($role, $actorPermissions)) {
                throw new ApiBusinessException(
                    message: 'Vous ne pouvez pas attribuer le rôle « '.$role->name.' ».',
                    errorCode: 'ROLE_NOT_ASSIGNABLE',
                    status: 403,
                );
            }
        }

        return $roles->sortBy('name')->values();
    }

    /**
     * Empêche de désactiver ou de déposséder le dernier administrateur actif.
     *
     * @param  array<int, string>  $newRoles
     */
    private function ensureLastAdministratorIsPreserved(User $user, array $newRoles): void
    {
        if (! $user->is_active) {
            return;
        }

        if (! $user->hasRole(self::ADMIN_ROLE)) {
            return;
        }

        if ($newRoles !== [] && in_array(self::ADMIN_ROLE, $newRoles, true)) {
            return;
        }

        if ($this->activeAdministratorCount(lock: true) > 1) {
            return;
        }

        throw new ApiBusinessException(
            message: 'Le dernier administrateur actif ne peut pas être désactivé ou perdre son rôle.',
            errorCode: 'LAST_ADMIN_PROTECTED',
            status: 409,
        );
    }

    private function activeAdministratorCount(bool $lock = false): int
    {
        $query = User::query()
            ->where('is_active', true)
            ->whereHas('roles', function (Builder $roleQuery): void {
                $roleQuery->where('name', self::ADMIN_ROLE)->where('guard_name', 'web');
            });

        if ($lock) {
            // Sérialise les opérations concurrentes sur les administrateurs actifs.
            return $query->lockForUpdate()->get()->count();
        }

        return $query->count();
    }

    /**
     * @return array<int, string>
     */
    private function permissionNames(User $actor): array
    {
        return $actor->getAllPermissions()->pluck('name')->unique()->values()->all();
    }

    /**
     * Un rôle est attribuable si toutes ses permissions sont déjà détenues par l'acteur.
     * Cela empêche toute élévation de privilèges par attribution de rôle.
     *
     * @param  array<int, string>  $actorPermissions
     */
    private function isAssignable(Role $role, array $actorPermissions): bool
    {
        $rolePermissions = $role->permissions->pluck('name')->all();

        return array_diff($rolePermissions, $actorPermissions) === [];
    }

    /**
     * @param  array<string, mixed>|null  $before
     * @param  array<string, mixed>|null  $after
     * @param  array<string, mixed>|null  $metadata
     */
    private function recordActivity(
        User $actor,
        string $action,
        User $user,
        ?array $before = null,
        ?array $after = null,
        ?array $metadata = null,
        ?string $ipAddress = null,
    ): void {
        ActivityLog::query()->create([
            'user_id' => $actor->id,
            'action' => $action,
            'subject_type' => User::class,
            'subject_id' => $user->id,
            'before' => $before,
            'after' => $after,
            'metadata' => $metadata,
            'ip_address' => $ipAddress,
        ]);
    }
}
