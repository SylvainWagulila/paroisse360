<?php

namespace App\Http\Resources\Api\V1;

use App\Models\Contribution;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

final class ContributionResource extends JsonResource
{
    /**
     * Transforme le modèle Contribution en représentation JSON conforme au contrat API.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        /** @var Contribution $contribution */
        $contribution = $this->resource;

        return [
            'id' => $contribution->id,
            'reference' => $contribution->reference,
            'member_id' => $contribution->member_id,
            'member' => $this->whenLoaded('member', fn (): ?array => $contribution->member ? [
                'id' => $contribution->member->id,
                'member_number' => $contribution->member->member_number,
                'full_name' => $this->memberFullName($contribution),
                'status' => $contribution->member->status,
            ] : null),
            'category_id' => $contribution->category_id,
            'category' => $this->whenLoaded('category', fn (): ?array => $contribution->category ? [
                'id' => $contribution->category->id,
                'name' => $contribution->category->name,
                'slug' => $contribution->category->slug,
            ] : null),
            'event_id' => $contribution->event_id,
            'event' => $this->whenLoaded('event', fn (): ?array => $contribution->event ? [
                'id' => $contribution->event->id,
                'title' => $contribution->event->title,
                'status' => $contribution->event->status,
            ] : null),
            'currency_id' => $contribution->currency_id,
            'currency' => $this->whenLoaded('currency', fn (): ?array => $contribution->currency ? [
                'id' => $contribution->currency->id,
                'code' => $contribution->currency->code,
                'name' => $contribution->currency->name,
                'symbol' => $contribution->currency->symbol,
            ] : null),
            'amount' => $contribution->amount !== null ? (string) $contribution->amount : null,
            'contributed_at' => $contribution->contributed_at?->toIso8601String(),
            'payment_method' => $contribution->payment_method,
            'notes' => $contribution->notes,
            'recorded_by' => $contribution->recorded_by,
            'recorded_by_user' => $this->whenLoaded('recordedBy', fn (): ?array => $contribution->recordedBy ? [
                'id' => $contribution->recordedBy->id,
                'name' => $contribution->recordedBy->name,
            ] : null),
            'status' => $contribution->status,
            'cancelled_at' => $contribution->cancelled_at?->toIso8601String(),
            'cancelled_by' => $contribution->cancelled_by,
            'cancelled_by_user' => $this->whenLoaded('cancelledBy', fn (): ?array => $contribution->cancelledBy ? [
                'id' => $contribution->cancelledBy->id,
                'name' => $contribution->cancelledBy->name,
            ] : null),
            'cancellation_reason' => $contribution->cancellation_reason,
            'created_at' => $contribution->created_at?->toIso8601String(),
            'updated_at' => $contribution->updated_at?->toIso8601String(),
        ];
    }

    private function memberFullName(Contribution $contribution): ?string
    {
        if (! $contribution->member) {
            return null;
        }

        $fullName = trim(collect([
            $contribution->member->last_name,
            $contribution->member->post_name,
            $contribution->member->first_name,
        ])->filter()->implode(' '));

        return $fullName !== '' ? $fullName : null;
    }
}
