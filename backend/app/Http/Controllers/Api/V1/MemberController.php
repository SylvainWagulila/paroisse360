<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\ArchiveMemberRequest;
use App\Http\Requests\Api\V1\ListMembersRequest;
use App\Http\Requests\Api\V1\StoreMemberRequest;
use App\Http\Requests\Api\V1\UpdateMemberRequest;
use App\Http\Resources\Api\V1\MemberResource;
use App\Models\Member;
use App\Services\MemberService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class MemberController extends Controller
{
    public function __construct(
        private readonly MemberService $memberService,
    ) {}

    /**
     * Liste paginée des fidèles avec recherche et filtres.
     */
    public function index(ListMembersRequest $request): JsonResponse
    {
        $paginator = $this->memberService->list($request->validated());

        return ApiResponse::paginated(
            paginator: $paginator,
            collection: MemberResource::collection($paginator->getCollection()),
        );
    }

    /**
     * Enregistre un nouveau fidèle.
     */
    public function store(StoreMemberRequest $request): JsonResponse
    {
        $member = $this->memberService->create(
            data: $request->validated(),
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new MemberResource($member),
            message: 'Fidèle créé avec succès.',
            status: 201,
        );
    }

    /**
     * Affiche la fiche détaillée d'un fidèle.
     */
    public function show(Member $member): JsonResponse
    {
        $member->load(['archivedBy:id,name', 'memberGroups:id,name']);

        return ApiResponse::success(
            data: new MemberResource($member),
            message: 'Détails du fidèle récupérés avec succès.',
        );
    }

    /**
     * Met à jour les informations d'un fidèle.
     */
    public function update(UpdateMemberRequest $request, Member $member): JsonResponse
    {
        $updatedMember = $this->memberService->update(
            member: $member,
            data: $request->validated(),
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new MemberResource($updatedMember),
            message: 'Fidèle mis à jour avec succès.',
        );
    }

    /**
     * Archive un fidèle sans suppression physique.
     */
    public function archive(ArchiveMemberRequest $request, Member $member): JsonResponse
    {
        $archivedMember = $this->memberService->archive(
            member: $member,
            actor: $request->user(),
            reason: $request->validated('reason'),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new MemberResource($archivedMember),
            message: 'Fidèle archivé avec succès.',
        );
    }

    /**
     * Restaure un fidèle précédemment archivé.
     */
    public function restore(Request $request, Member $member): JsonResponse
    {
        $restoredMember = $this->memberService->restore(
            member: $member,
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new MemberResource($restoredMember),
            message: 'Fidèle restauré avec succès.',
        );
    }
}

