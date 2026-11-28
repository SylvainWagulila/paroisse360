<?php

namespace Tests\Feature\Api\V1;

use Tests\TestCase;

class HealthTest extends TestCase
{
    public function test_health_endpoint_returns_a_successful_response(): void
    {
        $response = $this->getJson('/api/v1/health');

        $response
            ->assertOk()
            ->assertExactJson([
                'success' => true,
                'message' => 'Paroisse360 API is running',
                'data' => [
                    'status' => 'ok',
                ],
            ]);
    }

    public function test_unknown_api_route_returns_standard_error_payload(): void
    {
        $response = $this->getJson('/api/v1/does-not-exist');

        $response
            ->assertNotFound()
            ->assertJson([
                'success' => false,
                'message' => 'Ressource introuvable.',
                'code' => 'NOT_FOUND',
            ]);
    }
}
