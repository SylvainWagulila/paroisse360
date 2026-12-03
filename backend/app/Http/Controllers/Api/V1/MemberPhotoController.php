<?php

namespace App\Http\Controllers\Api\V1;

use App\Exceptions\ApiBusinessException;
use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\UploadMemberPhotoRequest;
use App\Http\Resources\Api\V1\MemberResource;
use App\Models\Member;
use App\Services\MemberPhotoService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

final class MemberPhotoController extends Controller
{
    public function __construct(
        private readonly MemberPhotoService $photoService,
    ) {}

    /**
     * Sert la photo privée d'un fidèle à un utilisateur autorisé.
     */
    public function show(Member $member): BinaryFileResponse
    {
        $file = $this->photoService->photoFile($member);

        if ($file === null) {
            throw new ApiBusinessException(
                message: 'Aucune photo n\'est associée à ce fidèle.',
                errorCode: 'PHOTO_NOT_FOUND',
                status: 404,
            );
        }

        return response()->file($file['path'], [
            'Content-Type' => $file['mime'],
            'Content-Length' => (string) $file['size'],
            'Content-Disposition' => 'inline; filename="'.$file['filename'].'"',
            'Cache-Control' => 'private, max-age=300, must-revalidate',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }

    /**
     * Enregistre ou remplace la photo d'un fidèle.
     */
    public function store(UploadMemberPhotoRequest $request, Member $member): JsonResponse
    {
        $updatedMember = $this->photoService->upload(
            member: $member,
            photo: $request->file('photo'),
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new MemberResource($updatedMember),
            message: 'Photo du fidèle mise à jour avec succès.',
        );
    }

    /**
     * Supprime la photo d'un fidèle sans supprimer le fidèle.
     */
    public function destroy(Request $request, Member $member): JsonResponse
    {
        $updatedMember = $this->photoService->delete(
            member: $member,
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new MemberResource($updatedMember),
            message: 'Photo du fidèle supprimée avec succès.',
        );
    }
}
