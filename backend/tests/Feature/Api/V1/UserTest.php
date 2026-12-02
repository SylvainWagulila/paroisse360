<?php

namespace Tests\Feature\Api\V1;

use App\Models\ActivityLog;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Spatie\Permission\Models\Permission;
use Spatie\Permission\Models\Role;
use Tests\TestCase;

class UserTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed();
    }

    private function createUserWithRole(string $role, bool $active = true, array $attributes = []): User
    {
        $user = User::factory()->create(array_merge([
            'is_active' => $active,
        ], $attributes));
        $user->syncRoles([$role]);

        return $user;
    }

    private function token(User $user): string
    {
        return $user->createToken('mobile')->plainTextToken;
    }

    private function createAccountManagerRole(): Role
    {
        $role = Role::query()->create([
            'name' => 'gestionnaire_comptes',
            'guard_name' => 'web',
        ]);

        $role->syncPermissions([
            'dashboard.view',
            'users.view',
            'users.create',
            'users.update',
            'users.deactivate',
            'users.manage_roles',
        ]);

        return $role;
    }

    public function test_guest_cannot_access_user_administration(): void
    {
        $this->getJson('/api/v1/users')
            ->assertStatus(401)
            ->assertJsonPath('code', 'UNAUTHENTICATED');
    }

    public function test_user_without_users_view_permission_cannot_list_users(): void
    {
        $secretary = $this->createUserWithRole('secretaire');

        $this->withToken($this->token($secretary))
            ->getJson('/api/v1/users')
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_authorized_user_can_list_users_with_search_filters_and_pagination(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');

        $treasurer = $this->createUserWithRole('tresorier', true, [
            'name' => 'Jean Trésorier',
            'email' => 'jean.tresorier@paroisse.test',
            'phone' => '+243990000111',
        ]);

        $inactiveSecretary = $this->createUserWithRole('secretaire', false, [
            'name' => 'Marie Secrétaire',
            'email' => 'marie.secretaire@paroisse.test',
        ]);

        $response = $this->withToken($this->token($admin))
            ->getJson('/api/v1/users?per_page=1');

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('meta.current_page', 1)
            ->assertJsonPath('meta.per_page', 1)
            ->assertJsonPath('meta.total', 3)
            ->assertJsonPath('meta.last_page', 3)
            ->assertJsonMissingPath('data.0.password');

        $this->assertCount(1, $response->json('data'));

        $this->withToken($this->token($admin))
            ->getJson('/api/v1/users?search=Trésorier')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $treasurer->id);

        $this->withToken($this->token($admin))
            ->getJson('/api/v1/users?role=tresorier')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $treasurer->id);

        $this->withToken($this->token($admin))
            ->getJson('/api/v1/users?is_active=0')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $inactiveSecretary->id);

        $this->withToken($this->token($admin))
            ->getJson('/api/v1/users?search=990000111')
            ->assertOk()
            ->assertJsonPath('meta.total', 1)
            ->assertJsonPath('data.0.id', $treasurer->id);
    }

    public function test_list_validates_query_parameters(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');

        $this->withToken($this->token($admin))
            ->getJson('/api/v1/users?per_page=500&sort_by=password&role=unknown_role&is_active=maybe')
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_ERROR')
            ->assertJsonValidationErrors(['per_page', 'sort_by', 'role', 'is_active']);
    }

    public function test_authorized_user_can_view_user_details(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');
        $target = $this->createUserWithRole('tresorier', true, [
            'name' => 'Trésorier Paroissial',
            'email' => 'tresorier@paroisse.test',
            'username' => 'tresorier',
            'phone' => '+243990000222',
        ]);

        $response = $this->withToken($this->token($admin))
            ->getJson('/api/v1/users/'.$target->id);

        $response->assertOk()
            ->assertJsonPath('data.id', $target->id)
            ->assertJsonPath('data.name', 'Trésorier Paroissial')
            ->assertJsonPath('data.email', 'tresorier@paroisse.test')
            ->assertJsonPath('data.username', 'tresorier')
            ->assertJsonPath('data.phone', '+243990000222')
            ->assertJsonPath('data.roles', ['tresorier'])
            ->assertJsonMissingPath('data.password');

        $this->assertContains('contributions.view', $response->json('data.permissions'));
    }

    public function test_show_returns_not_found_for_unknown_user(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');

        $this->withToken($this->token($admin))
            ->getJson('/api/v1/users/999999')
            ->assertStatus(404)
            ->assertJsonPath('code', 'NOT_FOUND');
    }

    public function test_authorized_user_can_create_user(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');

        $response = $this->withToken($this->token($admin))
            ->postJson('/api/v1/users', [
                'name' => 'Nouveau Trésorier',
                'username' => 'nouveau.tresorier',
                'email' => 'nouveau.tresorier@paroisse.test',
                'phone' => '+243990000333',
                'password' => 'secret-password',
                'roles' => ['tresorier'],
            ]);

        $response->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.name', 'Nouveau Trésorier')
            ->assertJsonPath('data.email', 'nouveau.tresorier@paroisse.test')
            ->assertJsonPath('data.is_active', true)
            ->assertJsonPath('data.roles', ['tresorier'])
            ->assertJsonMissingPath('data.password');

        $created = User::query()->where('email', 'nouveau.tresorier@paroisse.test')->firstOrFail();

        $this->assertTrue(Hash::check('secret-password', (string) $created->password));
        $this->assertNotSame('secret-password', $created->password);
        $this->assertTrue($created->hasRole('tresorier'));

        $this->assertDatabaseHas('activity_logs', [
            'user_id' => $admin->id,
            'action' => 'user.created',
            'subject_type' => User::class,
            'subject_id' => $created->id,
        ]);
    }

    public function test_create_validates_required_fields(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');

        $this->withToken($this->token($admin))
            ->postJson('/api/v1/users', [])
            ->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_ERROR')
            ->assertJsonValidationErrors(['name', 'email', 'password', 'roles']);
    }

    public function test_create_rejects_duplicate_email_and_username(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse', true, [
            'email' => 'existing@paroisse.test',
            'username' => 'existing',
        ]);

        $this->withToken($this->token($admin))
            ->postJson('/api/v1/users', [
                'name' => 'Doublon',
                'username' => 'existing',
                'email' => 'existing@paroisse.test',
                'password' => 'secret-password',
                'roles' => ['secretaire'],
            ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['email', 'username']);
    }

    public function test_create_rejects_unknown_role(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');

        $this->withToken($this->token($admin))
            ->postJson('/api/v1/users', [
                'name' => 'Rôle Inexistant',
                'email' => 'role.inexistant@paroisse.test',
                'password' => 'secret-password',
                'roles' => ['role_inexistant'],
            ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['roles.0']);
    }

    public function test_create_rejects_unauthorized_role_assignment(): void
    {
        $managerRole = $this->createAccountManagerRole();
        $manager = User::factory()->create(['is_active' => true]);
        $manager->syncRoles([$managerRole->name]);

        $this->withToken($this->token($manager))
            ->postJson('/api/v1/users', [
                'name' => 'Escalade',
                'email' => 'escalade@paroisse.test',
                'password' => 'secret-password',
                'roles' => ['admin_paroisse'],
            ])
            ->assertStatus(403)
            ->assertJsonPath('code', 'ROLE_NOT_ASSIGNABLE');

        $this->assertDatabaseMissing('users', ['email' => 'escalade@paroisse.test']);
    }

    public function test_authorized_user_can_update_user_information(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');
        $target = $this->createUserWithRole('secretaire', true, [
            'name' => 'Ancien Nom',
            'email' => 'ancien.secretaire@paroisse.test',
        ]);

        $this->withToken($this->token($admin))
            ->putJson('/api/v1/users/'.$target->id, [
                'name' => 'Nouveau Nom',
                'email' => 'nouveau.secretaire@paroisse.test',
                'phone' => '+243990000444',
            ])
            ->assertOk()
            ->assertJsonPath('data.name', 'Nouveau Nom')
            ->assertJsonPath('data.email', 'nouveau.secretaire@paroisse.test')
            ->assertJsonPath('data.phone', '+243990000444')
            ->assertJsonPath('data.roles', ['secretaire'])
            ->assertJsonMissingPath('data.password');

        $this->assertDatabaseHas('users', [
            'id' => $target->id,
            'name' => 'Nouveau Nom',
            'email' => 'nouveau.secretaire@paroisse.test',
        ]);

        $this->assertDatabaseHas('activity_logs', [
            'action' => 'user.updated',
            'subject_id' => $target->id,
        ]);
    }

    public function test_update_can_change_password_without_exposing_or_logging_it(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');
        $target = $this->createUserWithRole('secretaire');

        $response = $this->withToken($this->token($admin))
            ->putJson('/api/v1/users/'.$target->id, [
                'password' => 'nouveau-secret',
            ]);

        $response->assertOk()
            ->assertJsonMissingPath('data.password');

        $target->refresh();
        $this->assertTrue(Hash::check('nouveau-secret', (string) $target->password));

        $log = ActivityLog::query()
            ->where('action', 'user.updated')
            ->where('subject_id', $target->id)
            ->latest('id')
            ->firstOrFail();

        $this->assertSame(['password_changed' => true], $log->metadata);
        $this->assertArrayNotHasKey('password', $log->before ?? []);
        $this->assertArrayNotHasKey('password', $log->after ?? []);
    }

    public function test_update_rejects_duplicate_email(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');
        $first = $this->createUserWithRole('secretaire', true, ['email' => 'first@paroisse.test']);
        $this->createUserWithRole('tresorier', true, ['email' => 'second@paroisse.test']);

        $this->withToken($this->token($admin))
            ->putJson('/api/v1/users/'.$first->id, ['email' => 'second@paroisse.test'])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['email']);
    }

    public function test_authorized_user_can_update_roles(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');
        $target = $this->createUserWithRole('secretaire');

        $this->withToken($this->token($admin))
            ->putJson('/api/v1/users/'.$target->id.'/roles', [
                'roles' => ['tresorier', 'responsable_activites'],
            ])
            ->assertOk()
            ->assertJsonPath('data.roles', ['responsable_activites', 'tresorier']);

        $target->refresh();
        $this->assertTrue($target->hasAllRoles(['tresorier', 'responsable_activites']));

        $this->assertDatabaseHas('activity_logs', [
            'action' => 'user.roles_updated',
            'subject_id' => $target->id,
        ]);
    }

    public function test_update_roles_rejects_unknown_role(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');
        $target = $this->createUserWithRole('secretaire');

        $this->withToken($this->token($admin))
            ->putJson('/api/v1/users/'.$target->id.'/roles', [
                'roles' => ['role_inexistant'],
            ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['roles.0']);
    }

    public function test_update_roles_rejects_unauthorized_role_assignment(): void
    {
        $managerRole = $this->createAccountManagerRole();
        $manager = User::factory()->create(['is_active' => true]);
        $manager->syncRoles([$managerRole->name]);

        $target = $this->createUserWithRole('secretaire');

        $this->withToken($this->token($manager))
            ->putJson('/api/v1/users/'.$target->id.'/roles', [
                'roles' => ['admin_paroisse'],
            ])
            ->assertStatus(403)
            ->assertJsonPath('code', 'ROLE_NOT_ASSIGNABLE');

        $this->assertFalse($target->refresh()->hasRole('admin_paroisse'));
    }

    public function test_user_cannot_change_own_roles(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');

        $this->withToken($this->token($admin))
            ->putJson('/api/v1/users/'.$admin->id.'/roles', [
                'roles' => ['tresorier'],
            ])
            ->assertStatus(403)
            ->assertJsonPath('code', 'SELF_ROLE_CHANGE_FORBIDDEN');

        $this->assertTrue($admin->refresh()->hasRole('admin_paroisse'));
    }

    public function test_authorized_user_can_deactivate_and_activate_user(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');
        $target = $this->createUserWithRole('tresorier');
        $targetToken = $this->token($target);

        $this->withToken($this->token($admin))
            ->patchJson('/api/v1/users/'.$target->id.'/status', ['is_active' => false])
            ->assertOk()
            ->assertJsonPath('data.is_active', false);

        $this->assertFalse($target->refresh()->is_active);
        $this->assertSame(0, $target->tokens()->count());

        $this->app['auth']->forgetGuards();

        $this->withToken($targetToken)
            ->getJson('/api/v1/auth/me')
            ->assertStatus(401);

        $this->withToken($this->token($admin))
            ->patchJson('/api/v1/users/'.$target->id.'/status', ['is_active' => true])
            ->assertOk()
            ->assertJsonPath('data.is_active', true);

        $this->assertTrue($target->refresh()->is_active);

        $this->assertDatabaseHas('activity_logs', [
            'action' => 'user.deactivated',
            'subject_id' => $target->id,
        ]);
        $this->assertDatabaseHas('activity_logs', [
            'action' => 'user.activated',
            'subject_id' => $target->id,
        ]);
    }

    public function test_cannot_deactivate_last_active_administrator(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');

        $this->withToken($this->token($admin))
            ->patchJson('/api/v1/users/'.$admin->id.'/status', ['is_active' => false])
            ->assertStatus(409)
            ->assertJsonPath('code', 'LAST_ADMIN_PROTECTED');

        $this->assertTrue($admin->refresh()->is_active);
    }

    public function test_can_deactivate_administrator_when_another_active_administrator_exists(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');
        $secondAdmin = $this->createUserWithRole('admin_paroisse');

        $this->withToken($this->token($admin))
            ->patchJson('/api/v1/users/'.$secondAdmin->id.'/status', ['is_active' => false])
            ->assertOk()
            ->assertJsonPath('data.is_active', false);

        $this->assertFalse($secondAdmin->refresh()->is_active);
    }

    public function test_cannot_remove_administrator_role_from_last_active_administrator(): void
    {
        $managerRole = Role::query()->create([
            'name' => 'super_gestionnaire',
            'guard_name' => 'web',
        ]);
        $managerRole->syncPermissions(Permission::query()->pluck('name')->all());

        $manager = User::factory()->create(['is_active' => true]);
        $manager->syncRoles([$managerRole->name]);

        $lastAdmin = $this->createUserWithRole('admin_paroisse');

        $this->withToken($this->token($manager))
            ->putJson('/api/v1/users/'.$lastAdmin->id.'/roles', [
                'roles' => ['tresorier'],
            ])
            ->assertStatus(409)
            ->assertJsonPath('code', 'LAST_ADMIN_PROTECTED');

        $this->assertTrue($lastAdmin->refresh()->hasRole('admin_paroisse'));
    }

    public function test_roles_catalog_returns_roles_with_assignable_flags(): void
    {
        $admin = $this->createUserWithRole('admin_paroisse');

        $response = $this->withToken($this->token($admin))
            ->getJson('/api/v1/users/roles');

        $response->assertOk()
            ->assertJsonPath('success', true);

        $catalog = collect($response->json('data'))->keyBy('name');

        $this->assertCount(4, $catalog);
        $this->assertTrue($catalog['admin_paroisse']['assignable']);
        $this->assertTrue($catalog['tresorier']['assignable']);
        $this->assertContains('users.manage_roles', $catalog['admin_paroisse']['permissions']);
    }

    public function test_roles_catalog_flags_roles_beyond_actor_permissions_as_not_assignable(): void
    {
        $managerRole = $this->createAccountManagerRole();
        $manager = User::factory()->create(['is_active' => true]);
        $manager->syncRoles([$managerRole->name]);

        $response = $this->withToken($this->token($manager))
            ->getJson('/api/v1/users/roles');

        $response->assertOk();

        $catalog = collect($response->json('data'))->keyBy('name');

        $this->assertFalse($catalog['admin_paroisse']['assignable']);
        $this->assertFalse($catalog['tresorier']['assignable']);
        $this->assertFalse($catalog['secretaire']['assignable']);
    }

    public function test_roles_catalog_requires_manage_roles_permission(): void
    {
        $treasurer = $this->createUserWithRole('tresorier');

        $this->withToken($this->token($treasurer))
            ->getJson('/api/v1/users/roles')
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_user_administration_endpoints_enforce_their_permissions(): void
    {
        $secretary = $this->createUserWithRole('secretaire');
        $treasurer = $this->createUserWithRole('tresorier');
        $target = $this->createUserWithRole('responsable_activites');

        $this->withToken($this->token($secretary))
            ->postJson('/api/v1/users', [
                'name' => 'Interdit',
                'email' => 'interdit@paroisse.test',
                'password' => 'secret-password',
                'roles' => ['secretaire'],
            ])
            ->assertStatus(403);

        $this->withToken($this->token($treasurer))
            ->putJson('/api/v1/users/'.$target->id, ['name' => 'Interdit'])
            ->assertStatus(403);

        $this->withToken($this->token($treasurer))
            ->putJson('/api/v1/users/'.$target->id.'/roles', ['roles' => ['tresorier']])
            ->assertStatus(403);

        $this->withToken($this->token($treasurer))
            ->patchJson('/api/v1/users/'.$target->id.'/status', ['is_active' => false])
            ->assertStatus(403);
    }
}
