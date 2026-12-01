<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\DashboardChartsRequest;
use App\Http\Requests\Api\V1\DashboardRecentActivitiesRequest;
use App\Http\Requests\Api\V1\DashboardSummaryRequest;
use App\Http\Requests\Api\V1\DashboardUpcomingEventsRequest;
use App\Http\Resources\Api\V1\ContributionResource;
use App\Http\Resources\Api\V1\EventResource;
use App\Http\Resources\Api\V1\ExpenseResource;
use App\Services\DashboardService;
use App\Support\ApiResponse;
use App\Support\DashboardPeriod;
use Illuminate\Http\JsonResponse;

final class DashboardController extends Controller
{
    public function __construct(
        private readonly DashboardService $dashboardService,
    ) {}

    /**
     * Résumé consolidé du tableau de bord pour la période demandée.
     */
    public function summary(DashboardSummaryRequest $request): JsonResponse
    {
        return ApiResponse::success(
            data: $this->dashboardService->summary(
                user: $request->user(),
                period: DashboardPeriod::fromValidated($request->validated()),
                currencyCode: $request->validated('currency_code'),
            ),
            message: 'Résumé du tableau de bord récupéré avec succès.',
        );
    }

    /**
     * Séries temporelles des contributions et dépenses.
     */
    public function charts(DashboardChartsRequest $request): JsonResponse
    {
        $user = $request->user();
        $canViewContributions = $user->can('contributions.view');
        $canViewExpenses = $user->can('expenses.view');

        abort_unless(
            $canViewContributions || $canViewExpenses,
            403,
            "Vous n'êtes pas autorisé à consulter les statistiques financières.",
        );

        return ApiResponse::success(
            data: $this->dashboardService->charts(
                user: $user,
                period: DashboardPeriod::fromValidated($request->validated()),
                currencyCode: $request->validated('currency_code'),
                groupBy: (string) ($request->validated('group_by') ?? 'month'),
            ),
            message: 'Données des graphiques récupérées avec succès.',
        );
    }

    /**
     * Dernières contributions et dépenses accessibles à l'utilisateur.
     */
    public function recentActivities(DashboardRecentActivitiesRequest $request): JsonResponse
    {
        $user = $request->user();
        $canViewContributions = $user->can('contributions.view');
        $canViewExpenses = $user->can('expenses.view');

        abort_unless(
            $canViewContributions || $canViewExpenses,
            403,
            "Vous n'êtes pas autorisé à consulter les activités financières.",
        );

        $limit = (int) ($request->validated('limit') ?? 5);
        $data = [
            'access' => [
                'contributions' => $canViewContributions,
                'expenses' => $canViewExpenses,
            ],
        ];

        if ($canViewContributions) {
            $data['contributions'] = ContributionResource::collection(
                $this->dashboardService->recentContributions($limit),
            );
        }

        if ($canViewExpenses) {
            $data['expenses'] = ExpenseResource::collection(
                $this->dashboardService->recentExpenses($limit),
            );
        }

        return ApiResponse::success(
            data: $data,
            message: 'Activités récentes récupérées avec succès.',
        );
    }

    /**
     * Prochains événements non annulés.
     */
    public function upcomingEvents(DashboardUpcomingEventsRequest $request): JsonResponse
    {
        abort_unless(
            $request->user()->can('events.view'),
            403,
            "Vous n'êtes pas autorisé à consulter les événements.",
        );

        $limit = (int) ($request->validated('limit') ?? 5);

        return ApiResponse::success(
            data: [
                'events' => EventResource::collection(
                    $this->dashboardService->upcomingEvents($limit),
                ),
            ],
            message: 'Événements à venir récupérés avec succès.',
        );
    }
}
