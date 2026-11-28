<?php

namespace Tests\Feature\Api\V1;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

class ErrorHandlingTest extends TestCase
{
    public function test_validation_errors_use_the_standard_payload(): void
    {
        Route::post('/api/v1/_test/validate', function (Request $request): array {
            $request->validate(['name' => ['required']]);

            return ['ok' => true];
        });

        $this->postJson('/api/v1/_test/validate', [])
            ->assertUnprocessable()
            ->assertJson([
                'success' => false,
                'message' => 'Les données fournies sont invalides.',
                'code' => 'VALIDATION_ERROR',
            ])
            ->assertJsonStructure(['errors' => ['name']]);
    }

    public function test_forbidden_errors_use_the_standard_payload(): void
    {
        Route::get('/api/v1/_test/forbidden', function (): never {
            abort(403);
        });

        $this->getJson('/api/v1/_test/forbidden')
            ->assertForbidden()
            ->assertJson([
                'success' => false,
                'message' => "Vous n'êtes pas autorisé à effectuer cette action.",
                'code' => 'FORBIDDEN',
            ]);
    }
}
