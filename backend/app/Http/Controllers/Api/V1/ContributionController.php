<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\CancelContributionRequest;
use App\Http\Requests\Api\V1\ListContributionsRequest;
use App\Http\Requests\Api\V1\StoreContributionRequest;
use App\Http\Requests\Api\V1\UpdateContributionRequest;
use App\Http\Resources\Api\V1\ContributionResource;
use App\Models\Contribution;
use App\Services\ContributionService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

final class ContributionController extends Controller
{
    public function __construct(
        private readonly ContributionService $contributionService,
    ) {}

    /**
     * Liste paginée des contributions avec recherche et filtres.
     */
    public function index(ListContributionsRequest $request): JsonResponse
    {
        $paginator = $this->contributionService->list($request->validated());

        return ApiResponse::paginated(
            paginator: $paginator,
            collection: ContributionResource::collection($paginator->getCollection()),
        );
    }

    /**
     * Enregistre une nouvelle contribution.
     */
    public function store(StoreContributionRequest $request): JsonResponse
    {
        $contribution = $this->contributionService->create(
            data: $request->validated(),
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new ContributionResource($contribution),
            message: 'Contribution enregistrée avec succès.',
            status: 201,
        );
    }

    /**
     * Affiche les détails d'une contribution.
     */
    public function show(Contribution $contribution): JsonResponse
    {
        $contribution->load(ContributionService::eagerRelations());

        return ApiResponse::success(
            data: new ContributionResource($contribution),
            message: 'Détails de la contribution récupérés avec succès.',
        );
    }

    /**
     * Met à jour une contribution non annulée.
     */
    public function update(UpdateContributionRequest $request, Contribution $contribution): JsonResponse
    {
        $updatedContribution = $this->contributionService->update(
            contribution: $contribution,
            data: $request->validated(),
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new ContributionResource($updatedContribution),
            message: 'Contribution mise à jour avec succès.',
        );
    }

    /**
     * Annule une contribution sans suppression physique.
     */
    public function cancel(CancelContributionRequest $request, Contribution $contribution): JsonResponse
    {
        $cancelledContribution = $this->contributionService->cancel(
            contribution: $contribution,
            actor: $request->user(),
            reason: $request->validated('reason'),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new ContributionResource($cancelledContribution),
            message: 'Contribution annulée avec succès.',
        );
    }
}
