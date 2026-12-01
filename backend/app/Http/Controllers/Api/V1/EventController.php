<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\CancelEventRequest;
use App\Http\Requests\Api\V1\ListEventsRequest;
use App\Http\Requests\Api\V1\StoreEventRequest;
use App\Http\Requests\Api\V1\UpdateEventRequest;
use App\Http\Resources\Api\V1\EventResource;
use App\Models\Event;
use App\Services\EventService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

final class EventController extends Controller
{
    public function __construct(
        private readonly EventService $eventService,
    ) {}

    /**
     * Liste paginée des événements avec recherche et filtres.
     */
    public function index(ListEventsRequest $request): JsonResponse
    {
        $paginator = $this->eventService->list($request->validated());

        return ApiResponse::paginated(
            paginator: $paginator,
            collection: EventResource::collection($paginator->getCollection()),
        );
    }

    /**
     * Enregistre un nouvel événement paroissial.
     */
    public function store(StoreEventRequest $request): JsonResponse
    {
        $event = $this->eventService->create(
            data: $request->validated(),
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new EventResource($event),
            message: 'Événement créé avec succès.',
            status: 201,
        );
    }

    /**
     * Affiche les détails d'un événement.
     */
    public function show(Event $event): JsonResponse
    {
        $event->load(['manager:id,name', 'targetCurrency:id,code,name,symbol']);

        return ApiResponse::success(
            data: new EventResource($event),
            message: 'Détails de l\'événement récupérés avec succès.',
        );
    }

    /**
     * Met à jour les informations d'un événement.
     */
    public function update(UpdateEventRequest $request, Event $event): JsonResponse
    {
        $updatedEvent = $this->eventService->update(
            event: $event,
            data: $request->validated(),
            actor: $request->user(),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new EventResource($updatedEvent),
            message: 'Événement mis à jour avec succès.',
        );
    }

    /**
     * Annule un événement sans suppression physique.
     */
    public function cancel(CancelEventRequest $request, Event $event): JsonResponse
    {
        $cancelledEvent = $this->eventService->cancel(
            event: $event,
            actor: $request->user(),
            reason: $request->validated('reason'),
            ipAddress: $request->ip(),
        );

        return ApiResponse::success(
            data: new EventResource($cancelledEvent),
            message: 'Événement annulé avec succès.',
        );
    }
}

