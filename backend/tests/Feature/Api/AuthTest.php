<?php

namespace Tests\Feature\Api;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    public function test_login_with_valid_credentials_returns_token_and_authenticated_user(): void
    {
        $user = User::factory()->create([
            'email' => 'admin@paroisse.com',
            'password' => 'password',
        ]);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'admin@paroisse.com',
            'password' => 'password',
        ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Connexion réussie.')
            ->assertJsonPath('data.token_type', 'Bearer')
            ->assertJsonPath('data.user.id', $user->id)
            ->assertJsonPath('data.user.email', 'admin@paroisse.com')
            ->assertJsonPath('data.user.is_active', true);

        $this->assertNotEmpty($response->json('data.token'));

        $this->assertDatabaseHas('personal_access_tokens', [
            'tokenable_id' => $user->id,
            'tokenable_type' => User::class,
            'name' => 'mobile',
        ]);

        $this->assertNotNull($user->refresh()->last_login_at);
    }

    public function test_login_with_invalid_credentials_returns_unauthorized_error(): void
    {
        $user = User::factory()->create([
            'email' => 'admin@paroisse.com',
            'password' => 'password',
        ]);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'admin@paroisse.com',
            'password' => 'wrong-password',
        ]);

        $response->assertStatus(401)
            ->assertJsonPath('success', false)
            ->assertJsonPath('code', 'INVALID_CREDENTIALS');

        $this->assertDatabaseMissing('personal_access_tokens', [
            'tokenable_id' => $user->id,
            'name' => 'mobile',
        ]);
    }

    public function test_login_with_unknown_email_returns_generic_unauthorized_error(): void
    {
        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'unknown@paroisse.com',
            'password' => 'password',
        ]);

        $response->assertStatus(401)
            ->assertJsonPath('success', false)
            ->assertJsonPath('code', 'INVALID_CREDENTIALS');

        $this->assertSame('Identifiants incorrects.', $response->json('message'));
    }

    public function test_login_with_inactive_account_is_rejected(): void
    {
        $user = User::factory()->inactive()->create([
            'email' => 'inactive@paroisse.com',
            'password' => 'password',
        ]);

        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'inactive@paroisse.com',
            'password' => 'password',
        ]);

        $response->assertStatus(403)
            ->assertJsonPath('success', false)
            ->assertJsonPath('code', 'ACCOUNT_INACTIVE');

        $this->assertDatabaseMissing('personal_access_tokens', [
            'tokenable_id' => $user->id,
            'name' => 'mobile',
        ]);
    }

    public function test_login_validation_requires_email_and_password(): void
    {
        $response = $this->postJson('/api/v1/auth/login', [
            'email' => 'not-an-email',
            'password' => null,
        ]);

        $response->assertStatus(422)
            ->assertJsonPath('success', false)
            ->assertJsonPath('code', 'VALIDATION_ERROR')
            ->assertJsonValidationErrors(['email', 'password']);

        $response = $this->postJson('/api/v1/auth/login', []);

        $response->assertStatus(422)
            ->assertJsonPath('code', 'VALIDATION_ERROR');
    }

    public function test_login_is_rate_limited_after_five_attempts(): void
    {
        $user = User::factory()->create([
            'email' => 'admin@paroisse.com',
            'password' => 'password',
        ]);

        for ($attempt = 1; $attempt <= 5; $attempt++) {
            $this->postJson('/api/v1/auth/login', [
                'email' => 'admin@paroisse.com',
                'password' => 'wrong-password',
            ])->assertStatus(401);
        }

        $this->postJson('/api/v1/auth/login', [
            'email' => 'admin@paroisse.com',
            'password' => 'wrong-password',
        ])->assertStatus(429)
            ->assertJsonPath('success', false)
            ->assertJsonPath('code', 'TOO_MANY_REQUESTS');
    }

    public function test_authenticated_user_can_logout_and_token_is_revoked(): void
    {
        $user = User::factory()->create();

        $currentToken = $user->createToken('mobile')->plainTextToken;
        $otherToken = $user->createToken('mobile')->plainTextToken;

        $response = $this->withToken($currentToken)->postJson('/api/v1/auth/logout');

        $response->assertOk()
            ->assertJsonPath('success', true);

        $this->assertDatabaseMissing('personal_access_tokens', [
            'tokenable_id' => $user->id,
            'tokenable_type' => User::class,
            'name' => 'mobile',
            'token' => hash('sha256', $currentToken),
        ]);

        // Le token courant est révoqué, un autre token conservé reste valide.
        $this->withToken($otherToken)->getJson('/api/v1/auth/me')->assertOk();

        $this->app['auth']->forgetGuards();

        $this->withToken($currentToken)->getJson('/api/v1/auth/me')->assertUnauthorized();
    }

    public function test_logout_requires_authentication(): void
    {
        $this->postJson('/api/v1/auth/logout')
            ->assertStatus(401)
            ->assertJsonPath('code', 'UNAUTHENTICATED');
    }

    public function test_authenticated_user_can_retrieve_their_profile(): void
    {
        $user = User::factory()->create([
            'email' => 'admin@paroisse.com',
            'name' => 'Jean Administrateur',
        ]);

        $response = $this->withToken($user->createToken('mobile')->plainTextToken)->getJson('/api/v1/auth/me');

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.id', $user->id)
            ->assertJsonPath('data.name', 'Jean Administrateur')
            ->assertJsonPath('data.email', 'admin@paroisse.com')
            ->assertJsonPath('data.is_active', true)
            ->assertJsonStructure([
                'data' => [
                    'id',
                    'name',
                    'email',
                    'is_active',
                    'roles',
                    'permissions',
                ],
            ]);

        $this->assertSame([], $user->getRoleNames()->toArray());
        $this->assertSame([], $user->getPermissionNames()->toArray());
    }

    public function test_me_requires_authentication(): void
    {
        $this->getJson('/api/v1/auth/me')
            ->assertStatus(401)
            ->assertJsonPath('code', 'UNAUTHENTICATED');
    }
}
