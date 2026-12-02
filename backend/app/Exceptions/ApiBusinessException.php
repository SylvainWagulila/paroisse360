<?php

namespace App\Exceptions;

use RuntimeException;

/**
 * Exception métier exposable par l'API avec un code et un statut HTTP dédiés.
 *
 * Elle permet aux services de signaler un refus contrôlé (règle métier,
 * protection d'un compte sensible, etc.) sans exposer de détails internes.
 */
final class ApiBusinessException extends RuntimeException
{
    /**
     * @param  array<string, array<int, string>>|null  $errors
     */
    public function __construct(
        string $message,
        public readonly string $errorCode,
        public readonly int $status,
        public readonly ?array $errors = null,
    ) {
        parent::__construct($message);
    }
}
