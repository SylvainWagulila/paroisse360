<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\CancelExpenseRequest;
use App\Http\Requests\Api\V1\ListExpensesRequest;
use App\Http\Requests\Api\V1\StoreExpenseRequest;
use App\Http\Requests\Api\V1\UpdateExpenseRequest;
use App\Http\Resources\Api\V1\ExpenseResource;
use App\Models\Expense;
use App\Services\ExpenseService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

final class ExpenseController extends Controller
{
    public function __construct(
        private readonly ExpenseService $expenseService,
    ) {}

    /**
     * Liste paginée des dépenses avec recherche et filtres.
     */
    public function index(ListExpensesRequest $request): JsonResponse
    {
        $paginator = $this->expenseService->list($request->validated());

        return ApiResponse::paginated(
            paginator: $paginator,
            collection: ExpenseResource::collection($paginator->getCollection()),
        );
    }

    /**
     * Enregistre une nouvelle dépense.
     */
    public function store(StoreExpenseRequest $request): JsonResponse
    {
        $expense = $this->expenseService->create(
            data: $request->validated(),
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new ExpenseResource($expense),
            message: 'Dépense enregistrée avec succès.',
            status: 201,
        );
    }

    /**
     * Affiche les détails d'une dépense.
     */
    public function show(Expense $expense): JsonResponse
    {
        $expense->load(ExpenseService::eagerRelations());

        return ApiResponse::success(
            data: new ExpenseResource($expense),
            message: 'Détails de la dépense récupérés avec succès.',
        );
    }

    /**
     * Met à jour une dépense non annulée.
     */
    public function update(UpdateExpenseRequest $request, Expense $expense): JsonResponse
    {
        $updatedExpense = $this->expenseService->update(
            expense: $expense,
            data: $request->validated(),
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new ExpenseResource($updatedExpense),
            message: 'Dépense mise à jour avec succès.',
        );
    }

    /**
     * Annule une dépense sans suppression physique.
     */
    public function cancel(CancelExpenseRequest $request, Expense $expense): JsonResponse
    {
        $cancelledExpense = $this->expenseService->cancel(
            expense: $expense,
            actor: $request->user(),
            reason: $request->validated('reason'),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new ExpenseResource($cancelledExpense),
            message: 'Dépense annulée avec succès.',
        );
    }
}
