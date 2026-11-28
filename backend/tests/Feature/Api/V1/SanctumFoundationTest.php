<?php

namespace Tests\Feature\Api\V1;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class SanctumFoundationTest extends TestCase
{
    use RefreshDatabase;

    public function test_protected_route_rejects_unauthenticated_requests(): void
    {
        Route::middleware('auth:sanctum')->get('/api/v1/_test/protected', function (): array {
            return ['ok' => true];
        });

        $this->getJson('/api/v1/_test/protected')
            ->assertUnauthorized()
            ->assertJson([
                'success' => false,
                'message' => 'Authentification requise.',
                'code' => 'UNAUTHENTICATED',
            ]);
    }

    public function test_bearer_token_authenticates_protected_route(): void
    {
        Route::middleware('auth:sanctum')->get('/api/v1/_test/protected', function (Request $request): array {
            return ['user_id' => $request->user()?->id];
        });

        $user = User::factory()->create();
        $token = $user->createToken('test-token')->plainTextToken;

        $this->withHeader('Authorization', 'Bearer '.$token)
            ->getJson('/api/v1/_test/protected')
            ->assertOk()
            ->assertJson(['user_id' => $user->id]);
    }
}
