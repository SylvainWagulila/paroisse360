<?php

namespace App\Http\Resources\Api\V1;

use App\Models\Expense;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

final class ExpenseResource extends JsonResource
{
    /**
     * Transforme le modèle Expense en représentation JSON conforme au contrat API.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        /** @var Expense $expense */
        $expense = $this->resource;

        return [
            'id' => $expense->id,
            'reference' => $expense->reference,
            'label' => $expense->label,
            'category_id' => $expense->category_id,
            'category' => $this->whenLoaded('category', fn (): ?array => $expense->category ? [
                'id' => $expense->category->id,
                'name' => $expense->category->name,
                'slug' => $expense->category->slug,
            ] : null),
            'event_id' => $expense->event_id,
            'event' => $this->whenLoaded('event', fn (): ?array => $expense->event ? [
                'id' => $expense->event->id,
                'title' => $expense->event->title,
                'status' => $expense->event->status,
            ] : null),
            'currency_id' => $expense->currency_id,
            'currency' => $this->whenLoaded('currency', fn (): ?array => $expense->currency ? [
                'id' => $expense->currency->id,
                'code' => $expense->currency->code,
                'name' => $expense->currency->name,
                'symbol' => $expense->currency->symbol,
            ] : null),
            'amount' => $expense->amount !== null ? (string) $expense->amount : null,
            'spent_at' => $expense->spent_at?->toIso8601String(),
            'payment_method' => $expense->payment_method,
            'description' => $expense->description,
            'receipt_path' => $expense->receipt_path,
            'recorded_by' => $expense->recorded_by,
            'recorded_by_user' => $this->whenLoaded('recordedBy', fn (): ?array => $expense->recordedBy ? [
                'id' => $expense->recordedBy->id,
                'name' => $expense->recordedBy->name,
            ] : null),
            'status' => $expense->status,
            'cancelled_at' => $expense->cancelled_at?->toIso8601String(),
            'cancelled_by' => $expense->cancelled_by,
            'cancelled_by_user' => $this->whenLoaded('cancelledBy', fn (): ?array => $expense->cancelledBy ? [
                'id' => $expense->cancelledBy->id,
                'name' => $expense->cancelledBy->name,
            ] : null),
            'cancellation_reason' => $expense->cancellation_reason,
            'created_at' => $expense->created_at?->toIso8601String(),
            'updated_at' => $expense->updated_at?->toIso8601String(),
        ];
    }
}
