<?php

namespace App\Services;

use App\Exceptions\ApiBusinessException;
use App\Models\ActivityLog;
use App\Models\Member;
use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Throwable;

/**
 * Gestion du cycle de vie de la photo privée d'un fidèle.
 *
 * Les fichiers sont stockés sur le disque privé "local" (storage/app/private)
 * sous un nom aléatoire. Le chemin relatif est conservé dans members.photo_path
 * et n'est jamais exposé à l'API.
 */
final class MemberPhotoService
{
    public const DISK = 'local';

    public const DIRECTORY = 'members/photos';

    private const MAX_PHOTO_BYTES = 5_242_880;

    /**
     * @var array<string, string>
     */
    private const ALLOWED_MIME_TYPES = [
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
        'image/webp' => 'webp',
    ];

    /**
     * Enregistre ou remplace la photo d'un fidèle.
     */
    public function upload(
        Member $member,
        UploadedFile $photo,
        User $actor,
        ?string $ipAddress = null,
    ): Member {
        $mime = $photo->getMimeType();
        $extension = is_string($mime) ? (self::ALLOWED_MIME_TYPES[$mime] ?? null) : null;

        if ($extension === null) {
            throw new ApiBusinessException(
                message: 'Le contenu du fichier ne correspond pas à un format image autorisé.',
                errorCode: 'UNSUPPORTED_PHOTO_TYPE',
                status: 422,
            );
        }

        $filename = Str::uuid()->toString().'.'.$extension;
        $newPath = $this->storeFile($photo, $filename);

        try {
            [$updatedMember, $oldPath] = DB::transaction(function () use (
                $member,
                $newPath,
                $actor,
                $ipAddress,
            ): array {
                $lockedMember = Member::query()->lockForUpdate()->findOrFail($member->id);
                $oldPath = $lockedMember->photo_path;

                $lockedMember->forceFill(['photo_path' => $newPath])->save();

                $this->recordActivity(
                    actor: $actor,
                    action: 'member.photo.updated',
                    member: $lockedMember,
                    before: ['has_photo' => $oldPath !== null],
                    after: ['has_photo' => true],
                    metadata: ['replaced' => $oldPath !== null],
                    ipAddress: $ipAddress,
                );

                return [$lockedMember, $oldPath];
            });
        } catch (Throwable $exception) {
            $this->deleteQuietly($newPath);

            throw $exception;
        }

        if ($oldPath !== null && $oldPath !== $newPath) {
            $this->deleteQuietly($oldPath);
        }

        return $updatedMember->load(['archivedBy:id,name', 'memberGroups:id,name']);
    }

    /**
     * Supprime la photo sans supprimer le fidèle.
     */
    public function delete(Member $member, User $actor, ?string $ipAddress = null): Member
    {
        [$updatedMember, $oldPath] = DB::transaction(function () use (
            $member,
            $actor,
            $ipAddress,
        ): array {
            $lockedMember = Member::query()->lockForUpdate()->findOrFail($member->id);
            $oldPath = $lockedMember->photo_path;

            if ($oldPath === null) {
                throw new ApiBusinessException(
                    message: 'Aucune photo n\'est associée à ce fidèle.',
                    errorCode: 'PHOTO_NOT_FOUND',
                    status: 404,
                );
            }

            $lockedMember->forceFill(['photo_path' => null])->save();

            $this->recordActivity(
                actor: $actor,
                action: 'member.photo.deleted',
                member: $lockedMember,
                before: ['has_photo' => true],
                after: ['has_photo' => false],
                ipAddress: $ipAddress,
            );

            return [$lockedMember, $oldPath];
        });

        $this->deleteQuietly($oldPath);

        return $updatedMember->load(['archivedBy:id,name', 'memberGroups:id,name']);
    }

    /**
     * Retourne les informations du fichier privé à servir, ou null si absent.
     *
     * @return array{path: string, mime: string, size: int, filename: string}|null
     */
    public function photoFile(Member $member): ?array
    {
        $relativePath = $this->validatedRelativePath($member->photo_path);

        if ($relativePath === null) {
            return null;
        }

        $disk = Storage::disk(self::DISK);

        if (! $disk->exists($relativePath)) {
            return null;
        }

        $size = $disk->size($relativePath);
        $mime = $disk->mimeType($relativePath);

        if (! is_int($size) || $size <= 0 || $size > self::MAX_PHOTO_BYTES) {
            return null;
        }

        if (! is_string($mime) || ! array_key_exists($mime, self::ALLOWED_MIME_TYPES)) {
            return null;
        }

        $root = realpath($disk->path(''));
        $absolutePath = realpath($disk->path($relativePath));

        if ($root === false || $absolutePath === false) {
            return null;
        }

        $normalizedRoot = rtrim(str_replace('\\', '/', $root), '/').'/';
        $normalizedPath = str_replace('\\', '/', $absolutePath);

        if (! str_starts_with($normalizedPath, $normalizedRoot)) {
            return null;
        }

        return [
            'path' => $absolutePath,
            'mime' => $mime,
            'size' => $size,
            'filename' => 'photo-membre-'.$member->id.'.'.self::ALLOWED_MIME_TYPES[$mime],
        ];
    }

    private function storeFile(UploadedFile $photo, string $filename): string
    {
        try {
            $storedPath = $photo->storeAs(self::DIRECTORY, $filename, self::DISK);
        } catch (Throwable $exception) {
            Log::error('Échec du stockage de la photo d\'un fidèle.', [
                'exception' => $exception::class,
            ]);

            throw new ApiBusinessException(
                message: 'La photo n\'a pas pu être enregistrée.',
                errorCode: 'PHOTO_STORAGE_ERROR',
                status: 500,
            );
        }

        if (! is_string($storedPath) || $this->validatedRelativePath($storedPath) === null) {
            throw new ApiBusinessException(
                message: 'La photo n\'a pas pu être enregistrée.',
                errorCode: 'PHOTO_STORAGE_ERROR',
                status: 500,
            );
        }

        return $storedPath;
    }

    private function validatedRelativePath(?string $path): ?string
    {
        if (! is_string($path)) {
            return null;
        }

        $path = trim($path);

        if ($path === ''
            || str_contains($path, '..')
            || str_contains($path, '\\')
            || str_contains($path, "\0")
            || str_starts_with($path, '/')
            || ! str_starts_with($path, self::DIRECTORY.'/')) {
            return null;
        }

        return $path;
    }

    private function deleteQuietly(string $path): void
    {
        $relativePath = $this->validatedRelativePath($path);

        if ($relativePath === null) {
            Log::warning('Chemin de photo invalide ignoré lors du nettoyage.', [
                'path' => $path,
            ]);

            return;
        }

        try {
            if (! Storage::disk(self::DISK)->delete($relativePath)) {
                Log::warning('La photo n\'a pas pu être supprimée du disque privé.', [
                    'path' => $relativePath,
                ]);
            }
        } catch (Throwable $exception) {
            Log::warning('Erreur lors de la suppression d\'une photo.', [
                'path' => $relativePath,
                'exception' => $exception::class,
            ]);
        }
    }

    /**
     * @param  array<string, mixed>|null  $before
     * @param  array<string, mixed>|null  $after
     * @param  array<string, mixed>|null  $metadata
     */
    private function recordActivity(
        User $actor,
        string $action,
        Member $member,
        ?array $before = null,
        ?array $after = null,
        ?array $metadata = null,
        ?string $ipAddress = null,
    ): void {
        ActivityLog::query()->create([
            'user_id' => $actor->id,
            'action' => $action,
            'subject_type' => Member::class,
            'subject_id' => $member->id,
            'before' => $before,
            'after' => $after,
            'metadata' => $metadata,
            'ip_address' => $ipAddress,
        ]);
    }
}
