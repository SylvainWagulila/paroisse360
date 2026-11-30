<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\LoginRequest;
use App\Http\Resources\Api\V1\UserResource;
use App\Models\User;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

final class AuthController extends Controller
{
    /**
     * Authentifie un utilisateur et émet un token Sanctum Bearer.
     */
    public function login(LoginRequest $request): JsonResponse
    {
        $user = User::query()->where('email', (string) $request->string('email'))->first();

        if ($user === null || ! Hash::check((string) $request->string('password'), (string) $user->password)) {
            return ApiResponse::error(
                message: 'Identifiants incorrects.',
                code: 'INVALID_CREDENTIALS',
                status: 401,
            );
        }

        if (! $user->is_active) {
            return ApiResponse::error(
                message: 'Ce compte est désactivé.',
                code: 'ACCOUNT_INACTIVE',
                status: 403,
            );
        }

        $user->forceFill([
            'last_login_at' => now(),
        ])->save();

        $token = $user->createToken('mobile')->plainTextToken;

        return ApiResponse::success(
            data: [
                'token' => $token,
                'token_type' => 'Bearer',
                'user' => new UserResource($user),
            ],
            message: 'Connexion réussie.',
            status: 200,
        );
    }

    /**
     * Révoque le token Bearer courant.
     */
    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return ApiResponse::success(
            message: 'Déconnexion réussie.',
        );
    }

    /**
     * Retourne les informations de l'utilisateur authentifié.
     */
    public function me(Request $request): JsonResponse
    {
        $user = $request->user();

        return ApiResponse::success(
            data: new UserResource($user),
        );
    }
}
