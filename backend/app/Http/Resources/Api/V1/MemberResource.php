<?php

namespace App\Http\Resources\Api\V1;

use App\Models\Member;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

final class MemberResource extends JsonResource
{
    /**
     * Transforme le modèle Member en représentation JSON conforme au contrat API.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        /** @var Member $member */
        $member = $this->resource;

        $fullName = trim(collect([
            $member->last_name,
            $member->post_name,
            $member->first_name,
        ])->filter()->implode(' '));

        return [
            'id' => $member->id,
            'member_number' => $member->member_number,
            'last_name' => $member->last_name,
            'post_name' => $member->post_name,
            'first_name' => $member->first_name,
            'full_name' => $fullName,
            'phone' => $member->phone,
            'email' => $member->email,
            'has_photo' => $member->photo_path !== null,
            'photo_url' => $member->photo_path !== null
                ? route('api.v1.members.photo.show', ['member' => $member->id], false)
                : null,
            'gender' => $member->gender,
            'birth_date' => $member->birth_date?->toDateString(),
            'address' => $member->address,
            'registration_date' => $member->registration_date?->toDateString(),
            'notes' => $member->notes,
            'status' => $member->status,
            'archived_at' => $member->archived_at?->toIso8601String(),
            'archived_by' => $member->archived_by,
            'archived_by_user' => $this->whenLoaded('archivedBy', fn (): ?array => $member->archivedBy ? [
                'id' => $member->archivedBy->id,
                'name' => $member->archivedBy->name,
            ] : null),
            'groups' => $this->whenLoaded('memberGroups', fn () => $member->memberGroups->map(fn ($group): array => [
                'id' => $group->id,
                'name' => $group->name,
            ])->values()),
            'created_at' => $member->created_at?->toIso8601String(),
            'updated_at' => $member->updated_at?->toIso8601String(),
        ];
    }
}
