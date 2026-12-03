<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Member;
use App\Services\MemberVerificationService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Vérification publique d'une carte de membre à partir du QR code.
 *
 * La route est volontairement accessible sans authentification, mais exige
 * une signature Laravel valide. La limitation de fréquence est appliquée au
 * niveau de la route.
 */
final class PublicMemberVerificationController extends Controller
{
    public function __construct(
        private readonly MemberVerificationService $verificationService,
    ) {}

    public function show(Request $request, string $member): JsonResponse
    {
        if (! $request->hasValidSignature()) {
            return ApiResponse::error(
                message: 'Carte invalide ou vérification impossible.',
                code: 'INVALID_VERIFICATION_SIGNATURE',
                status: 403,
            );
        }

        $memberModel = Member::query()->find((int) $member);

        if ($memberModel === null) {
            return ApiResponse::error(
                message: 'Carte invalide ou membre introuvable.',
                code: 'VERIFICATION_MEMBER_NOT_FOUND',
                status: 404,
            );
        }

        return ApiResponse::success(
            data: $this->verificationService->verify($memberModel),
            message: 'Vérification de la carte effectuée.',
        );
    }
}
