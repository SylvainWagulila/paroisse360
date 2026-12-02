<?php

namespace App\Exceptions;

use App\Support\ApiResponse;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Http\Exceptions\ThrottleRequestsException;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;
use Throwable;

/**
 * Convertit les exceptions de l'API en réponses JSON conformes au contrat.
 *
 * Les détails internes (traces, messages SQL, etc.) ne sont jamais exposés.
 */
final class ApiExceptionRenderer
{
    public static function register(Exceptions $exceptions): void
    {
        $exceptions->render(function (Throwable $exception, Request $request) {
            if (! $request->is('api/*') && ! $request->expectsJson()) {
                return null;
            }

            return self::render($exception);
        });
    }

    private static function render(Throwable $exception)
    {
        if ($exception instanceof ValidationException) {
            return ApiResponse::error(
                message: 'Les données fournies sont invalides.',
                code: 'VALIDATION_ERROR',
                status: 422,
                errors: $exception->errors(),
            );
        }

        if ($exception instanceof ApiBusinessException) {
            return ApiResponse::error(
                message: $exception->getMessage(),
                code: $exception->errorCode,
                status: $exception->status,
                errors: $exception->errors,
            );
        }

        if ($exception instanceof AuthenticationException) {
            return ApiResponse::error(
                message: 'Authentification requise.',
                code: 'UNAUTHENTICATED',
                status: 401,
            );
        }

        if ($exception instanceof AuthorizationException) {
            return ApiResponse::error(
                message: "Vous n'êtes pas autorisé à effectuer cette action.",
                code: 'FORBIDDEN',
                status: 403,
            );
        }

        if ($exception instanceof ModelNotFoundException || $exception instanceof NotFoundHttpException) {
            return ApiResponse::error(
                message: 'Ressource introuvable.',
                code: 'NOT_FOUND',
                status: 404,
            );
        }

        if ($exception instanceof ThrottleRequestsException) {
            return ApiResponse::error(
                message: 'Trop de requêtes. Veuillez patienter avant de réessayer.',
                code: 'TOO_MANY_REQUESTS',
                status: 429,
            );
        }

        if ($exception instanceof HttpExceptionInterface) {
            $status = $exception->getStatusCode();

            return ApiResponse::error(
                message: self::httpMessage($status),
                code: self::httpCode($status),
                status: $status,
            );
        }

        return ApiResponse::error(
            message: 'Une erreur interne est survenue.',
            code: 'SERVER_ERROR',
            status: 500,
        );
    }

    private static function httpCode(int $status): string
    {
        return match ($status) {
            400 => 'BAD_REQUEST',
            401 => 'UNAUTHENTICATED',
            403 => 'FORBIDDEN',
            404 => 'NOT_FOUND',
            405 => 'METHOD_NOT_ALLOWED',
            409 => 'CONFLICT',
            429 => 'TOO_MANY_REQUESTS',
            default => $status >= 500 ? 'SERVER_ERROR' : 'REQUEST_ERROR',
        };
    }

    private static function httpMessage(int $status): string
    {
        return match ($status) {
            400 => 'Requête incorrecte.',
            401 => 'Authentification requise.',
            403 => "Vous n'êtes pas autorisé à effectuer cette action.",
            404 => 'Ressource introuvable.',
            405 => 'Méthode HTTP non autorisée.',
            409 => 'Conflit de données.',
            429 => 'Trop de requêtes. Veuillez patienter avant de réessayer.',
            default => $status >= 500
                ? 'Une erreur interne est survenue.'
                : 'La requête ne peut pas être traitée.',
        };
    }
}
