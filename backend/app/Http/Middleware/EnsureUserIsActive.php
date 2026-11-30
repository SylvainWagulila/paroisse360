<?php

namespace App\Http\Middleware;

use App\Support\ApiResponse;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

final class EnsureUserIsActive
{
    /**
     * Vérifie que le compte utilisateur authentifié est actif.
     *
     * Doit être utilisé après le middleware d'authentification (auth:sanctum)
     * afin de ne s'appliquer qu'aux requêtes authentifiées.
     *
     * @param  Closure(Request): (Response)  $next
     */
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if ($user !== null && ! $user->is_active) {
            return ApiResponse::error(
                message: 'Ce compte est désactivé.',
                code: 'ACCOUNT_INACTIVE',
                status: 403,
            );
        }

        return $next($request);
    }
}
