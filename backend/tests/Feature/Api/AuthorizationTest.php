<?php

namespace Tests\Feature\Api;

use App\Http\Middleware\EnsureUserIsActive;
use App\Models\User;
use App\Support\ApiResponse;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class AuthorizationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->definePermissionCheckRoute();
    }

    protected function definePermissionCheckRoute(): void
    {
        Route::middleware([
            'auth:sanctum',
            EnsureUserIsActive::class,
            'permission:contributions.create',
        ])
            ->prefix('/api/v1')
            ->get('/auth/permission-check', fn () => ApiResponse::success(data: ['status' => 'ok']))
            ->name('api.v1.auth.permission-check');
    }

    public function test_authenticated_user_with_required_permission_can_access_protected_route(): void
    {
        $this->seed();

        $user = User::factory()->create([
            'email' => 'tresorier@paroisse.com',
            'password' => 'password',
        ]);
        $user->syncRoles(['tresorier']);

        $response = $this->withToken($user->createToken('mobile')->plainTextToken)
            ->getJson('/api/v1/auth/permission-check');

        $response->assertOk()
            ->assertJsonPath('success', true);
    }

    public function test_user_without_required_permission_gets_forbidden_error(): void
    {
        $this->seed();

        $user = User::factory()->create([
            'email' => 'anonymous@paroisse.com',
            'password' => 'password',
        ]);
        $user->syncRoles(['responsable_activites']);

        $response = $this->withToken($user->createToken('mobile')->plainTextToken)
            ->getJson('/api/v1/auth/permission-check');

        $response->assertStatus(403)
            ->assertJsonPath('success', false)
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_inactive_user_token_is_rejected_on_protected_route(): void
    {
        $this->seed();

        $user = User::factory()->inactive()->create([
            'email' => 'inactive@paroisse.com',
            'password' => 'password',
        ]);
        $user->syncRoles(['tresorier']);

        $response = $this->withToken($user->createToken('mobile')->plainTextToken)
            ->getJson('/api/v1/auth/permission-check');

        $response->assertStatus(403)
            ->assertJsonPath('success', false)
            ->assertJsonPath('code', 'ACCOUNT_INACTIVE');
    }

    public function test_guest_cannot_access_protected_route(): void
    {
        $this->getJson('/api/v1/auth/permission-check')
            ->assertStatus(401)
            ->assertJsonPath('code', 'UNAUTHENTICATED');
    }
}
