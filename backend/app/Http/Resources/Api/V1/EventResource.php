<?php

namespace App\Http\Resources\Api\V1;

use App\Models\Event;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

final class EventResource extends JsonResource
{
    /**
     * Transforme le modèle Event en représentation JSON conforme au contrat API.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        /** @var Event $event */
        $event = $this->resource;

        return [
            'id' => $event->id,
            'title' => $event->title,
            'description' => $event->description,
            'type' => $event->type,
            'starts_at' => $event->starts_at?->toIso8601String(),
            'ends_at' => $event->ends_at?->toIso8601String(),
            'location' => $event->location,
            'manager_id' => $event->manager_id,
            'manager' => $this->whenLoaded('manager', fn (): ?array => $event->manager ? [
                'id' => $event->manager->id,
                'name' => $event->manager->name,
            ] : null),
            'status' => $event->status,
            'collection_target' => $event->collection_target !== null ? (string) $event->collection_target : null,
            'target_currency_id' => $event->target_currency_id,
            'target_currency' => $this->whenLoaded('targetCurrency', fn (): ?array => $event->targetCurrency ? [
                'id' => $event->targetCurrency->id,
                'code' => $event->targetCurrency->code,
                'name' => $event->targetCurrency->name,
                'symbol' => $event->targetCurrency->symbol,
            ] : null),
            'created_at' => $event->created_at?->toIso8601String(),
            'updated_at' => $event->updated_at?->toIso8601String(),
        ];
    }
}

