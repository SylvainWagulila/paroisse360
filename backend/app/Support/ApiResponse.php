<?php

namespace App\Support;

use Illuminate\Http\JsonResponse;

/**
 * Réponses JSON standardisées de l'API Paroisse360.
 *
 * Format de succès :
 *   { "success": true, "message": "...", "data": ... }
 *
 * Format d'erreur :
 *   { "success": false, "message": "...", "code": "...", "errors": ... }
 */
final class ApiResponse
{
    public static function success(
        mixed $data = null,
        string $message = 'Opération effectuée avec succès.',
        int $status = 200,
    ): JsonResponse {
        $payload = [
            'success' => true,
            'message' => $message,
        ];

        if ($data !== null) {
            $payload['data'] = $data;
        }

        return response()->json($payload, $status);
    }

    /**
     * @param  array<string, array<int, string>>|null  $errors
     */
    public static function error(
        string $message,
        string $code,
        int $status,
        ?array $errors = null,
    ): JsonResponse {
        $payload = [
            'success' => false,
            'message' => $message,
            'code' => $code,
        ];

        if ($errors !== null) {
            $payload['errors'] = $errors;
        }

        return response()->json($payload, $status);
    }
}
