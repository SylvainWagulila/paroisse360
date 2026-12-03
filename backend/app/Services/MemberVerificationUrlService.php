<?php

namespace App\Services;

use App\Exceptions\ApiBusinessException;
use App\Models\Member;

/**
 * Construit l'URL publique signée encodée dans le QR code d'une carte.
 *
 * L'URL ne contient que l'identifiant technique du membre et une signature
 * HMAC-SHA256 calculée avec la clé applicative. Aucune donnée personnelle
 * (nom, téléphone, adresse, date de naissance, email, notes) n'y figure.
 */
final class MemberVerificationUrlService
{
    public const ROUTE_NAME = 'api.v1.public.member-verifications.show';

    public function for(Member $member): string
    {
        $baseUrl = $this->baseUrl();
        $relativePath = route(self::ROUTE_NAME, ['member' => $member->id], false);

        $url = rtrim($baseUrl, '/').'/'.ltrim($relativePath, '/');
        $signature = hash_hmac('sha256', $url, $this->signingKey());

        return $url.'?signature='.$signature;
    }

    /**
     * Retourne l'URL publique configurée après validation stricte.
     */
    public function baseUrl(): string
    {
        $configuredUrl = config('paroisse360.cards.verification_base_url');

        if (! is_string($configuredUrl) || trim($configuredUrl) === '') {
            throw $this->configurationException();
        }

        $baseUrl = rtrim(trim($configuredUrl), '/');
        $parts = parse_url($baseUrl);

        if ($parts === false || ! isset($parts['scheme'], $parts['host'])) {
            throw $this->configurationException();
        }

        $scheme = strtolower($parts['scheme']);
        $host = strtolower($parts['host']);

        if (! in_array($scheme, ['http', 'https'], true)
            || $host === ''
            || $host === 'localhost'
            || str_ends_with($host, '.localhost')
            || str_ends_with($host, '.local')
            || filter_var(trim($host, '[]'), FILTER_VALIDATE_IP) !== false
            || isset($parts['user'])
            || isset($parts['pass'])
            || isset($parts['query'])
            || isset($parts['fragment'])
            || (isset($parts['path']) && ! in_array($parts['path'], ['', '/'], true))) {
            throw $this->configurationException();
        }

        $portNumber = $parts['port'] ?? null;
        $isDefaultPort = ($scheme === 'https' && $portNumber === 443)
            || ($scheme === 'http' && $portNumber === 80);

        $port = $portNumber !== null && ! $isDefaultPort ? ':'.$portNumber : '';

        return $scheme.'://'.$host.$port;
    }

    private function signingKey(): string
    {
        $key = config('app.key');

        if (! is_string($key) || $key === '') {
            throw new ApiBusinessException(
                message: 'La clé applicative est absente : impossible de signer les cartes.',
                errorCode: 'CARD_SIGNING_KEY_MISSING',
                status: 500,
            );
        }

        return $key;
    }

    private function configurationException(): ApiBusinessException
    {
        return new ApiBusinessException(
            message: 'La génération de la carte nécessite une URL publique de vérification valide. Configurez PAROISSE360_CARD_VERIFICATION_URL ou APP_URL avec un domaine public, sans localhost ni adresse IP locale.',
            errorCode: 'CARD_VERIFICATION_URL_INVALID',
            status: 500,
        );
    }
}
