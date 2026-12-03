<?php

namespace App\Services;

use App\Models\Member;
use App\Models\ParishSetting;
use App\Reporting\MemberCardQrCode;
use Illuminate\Support\Facades\Storage;

/**
 * Construction en lecture seule des données de la carte d'identification.
 *
 * Le service ne modifie aucune donnée. Il ne présente que les informations
 * réellement disponibles : aucun champ facultatif absent n'est inventé, la
 * photo n'est renseignée que si un fichier privé exploitable existe et le logo
 * paroissial n'est résolu que dans des répertoires locaux maîtrisés.
 */
final class MemberCardService
{
    private const STATUS_LABELS = [
        Member::STATUS_ACTIVE => 'Actif',
        Member::STATUS_ARCHIVED => 'Archivé',
    ];

    private const ALLOWED_LOGO_MIME_TYPES = [
        'image/png',
        'image/jpeg',
        'image/gif',
    ];

    private const ALLOWED_PHOTO_MIME_TYPES = [
        'image/jpeg',
        'image/png',
        'image/webp',
    ];

    private const MAX_LOGO_BYTES = 2_097_152;

    private const MAX_PHOTO_BYTES = 5_242_880;

    private const PHOTO_MAX_WIDTH_POINTS = 48.0;

    private const PHOTO_MAX_HEIGHT_POINTS = 56.0;

    public function __construct(
        private readonly MemberVerificationUrlService $verificationUrlService,
        private readonly MemberCardQrCode $qrCode,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function build(Member $member): array
    {
        $photo = $this->memberPhoto($member->photo_path);
        $verificationUrl = $this->verificationUrlService->for($member);

        return [
            'parish' => $this->parishIdentity(),
            'member' => [
                'full_name' => $this->fullName($member),
                'member_number' => $member->member_number,
                'initials' => $this->initials($member),
                'photo' => $photo['data_uri'] ?? null,
                'photo_width' => $photo['width'] ?? null,
                'photo_height' => $photo['height'] ?? null,
                'status' => [
                    'code' => $member->status,
                    'label' => $this->statusLabel($member->status),
                ],
                'registration_date' => $member->registration_date?->format('d/m/Y'),
            ],
            'verification' => [
                'url' => $verificationUrl,
                'qr' => $this->qrCode->dataUri($verificationUrl),
            ],
        ];
    }

    /**
     * @return array{name: string, address: ?string, phone: ?string, email: ?string, logo: ?string}
     */
    private function parishIdentity(): array
    {
        $settings = ParishSetting::query()->orderBy('id')->first();

        return [
            'name' => $settings?->parish_name ?: (string) config('app.name', 'Paroisse360'),
            'address' => $settings?->address,
            'phone' => $settings?->phone,
            'email' => $settings?->email,
            'logo' => $this->parishLogoData($settings?->logo_path),
        ];
    }

    private function fullName(Member $member): string
    {
        $fullName = trim(collect([
            $member->last_name,
            $member->post_name,
            $member->first_name,
        ])->filter(fn (?string $part): bool => $part !== null && trim($part) !== '')
            ->implode(' '));

        return $fullName !== '' ? $fullName : 'Nom non renseigné';
    }

    private function initials(Member $member): string
    {
        $initials = '';

        if ($member->first_name !== null && trim($member->first_name) !== '') {
            $initials .= mb_substr(trim($member->first_name), 0, 1);
        }

        if ($member->last_name !== null && trim($member->last_name) !== '') {
            $initials .= mb_substr(trim($member->last_name), 0, 1);
        }

        $initials = mb_strtoupper($initials);

        return $initials !== '' ? $initials : '?';
    }

    private function statusLabel(?string $status): string
    {
        if ($status === null || trim($status) === '') {
            return 'Non défini';
        }

        return self::STATUS_LABELS[$status] ?? ucfirst($status);
    }

    /**
     * Charge la photo privée et la redimensionne virtuellement pour la carte.
     *
     * @return array{data_uri: string, width: float, height: float}|null
     */
    private function memberPhoto(?string $photoPath): ?array
    {
        if ($photoPath === null
            || str_contains($photoPath, '..')
            || str_contains($photoPath, '\\')
            || str_contains($photoPath, "\0")
            || str_starts_with($photoPath, '/')
            || ! str_starts_with($photoPath, MemberPhotoService::DIRECTORY.'/')) {
            return null;
        }

        $disk = Storage::disk(MemberPhotoService::DISK);

        if (! $disk->exists($photoPath)) {
            return null;
        }

        $size = $disk->size($photoPath);

        if (! is_int($size) || $size <= 0 || $size > self::MAX_PHOTO_BYTES) {
            return null;
        }

        $contents = $disk->get($photoPath);

        if (! is_string($contents) || $contents === '') {
            return null;
        }

        $info = @getimagesizefromstring($contents);

        if (! is_array($info)) {
            return null;
        }

        $mime = $info['mime'] ?? null;
        $sourceWidth = $info[0] ?? null;
        $sourceHeight = $info[1] ?? null;

        if (! is_string($mime)
            || ! in_array($mime, self::ALLOWED_PHOTO_MIME_TYPES, true)
            || ! is_int($sourceWidth)
            || ! is_int($sourceHeight)
            || $sourceWidth <= 0
            || $sourceHeight <= 0) {
            return null;
        }

        $scale = min(
            self::PHOTO_MAX_WIDTH_POINTS / $sourceWidth,
            self::PHOTO_MAX_HEIGHT_POINTS / $sourceHeight,
        );

        return [
            'data_uri' => 'data:'.$mime.';base64,'.base64_encode($contents),
            'width' => round($sourceWidth * $scale, 2),
            'height' => round($sourceHeight * $scale, 2),
        ];
    }

    /**
     * Retourne le logo paroissial sous forme de data URI, ou null si aucun
     * fichier local sûr et lisible n'est configuré.
     */
    private function parishLogoData(?string $logoPath): ?string
    {
        $path = $this->resolveLocalImagePath($logoPath);

        if ($path === null) {
            return null;
        }

        $size = @filesize($path);

        if ($size === false || $size <= 0 || $size > self::MAX_LOGO_BYTES) {
            return null;
        }

        $info = @getimagesize($path);
        $mime = is_array($info) ? ($info['mime'] ?? null) : null;

        if (! is_string($mime) || ! in_array($mime, self::ALLOWED_LOGO_MIME_TYPES, true)) {
            return null;
        }

        $contents = @file_get_contents($path);

        if ($contents === false || $contents === '') {
            return null;
        }

        return 'data:'.$mime.';base64,'.base64_encode($contents);
    }

    /**
     * Résout un chemin relatif uniquement dans les répertoires publics locaux
     * autorisés. Les URLs distantes, chemins absolus et traversées de dossier
     * sont rejetés.
     */
    private function resolveLocalImagePath(?string $logoPath): ?string
    {
        if ($logoPath === null) {
            return null;
        }

        $relative = trim($logoPath);

        if ($relative === ''
            || str_contains($relative, '..')
            || str_starts_with($relative, '/')
            || str_starts_with($relative, '\\')
            || preg_match('#^[a-z][a-z0-9+.-]*:#i', $relative) === 1) {
            return null;
        }

        $relative = ltrim(str_replace('\\', '/', $relative), '/');
        $roots = [public_path(), storage_path('app/public')];

        foreach ($roots as $root) {
            $realRoot = realpath($root);

            if ($realRoot === false) {
                continue;
            }

            $realPath = realpath(
                $realRoot.DIRECTORY_SEPARATOR.str_replace('/', DIRECTORY_SEPARATOR, $relative),
            );

            if ($realPath === false) {
                continue;
            }

            $normalizedRoot = rtrim(str_replace('\\', '/', $realRoot), '/').'/';
            $normalizedPath = str_replace('\\', '/', $realPath);

            if (! str_starts_with($normalizedPath, $normalizedRoot)) {
                continue;
            }

            if (is_file($realPath) && is_readable($realPath)) {
                return $realPath;
            }
        }

        return null;
    }
}
