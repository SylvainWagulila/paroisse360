<?php

namespace App\Http\Requests\Api\V1;

use App\Models\Member;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListMembersRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, array<int, mixed>>
     */
    public function rules(): array
    {
        return [
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', 'string', Rule::in([Member::STATUS_ACTIVE, Member::STATUS_ARCHIVED])],
            'gender' => ['nullable', 'string', Rule::in(['male', 'female'])],
            'group_id' => ['nullable', 'integer', 'exists:member_groups,id'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
            'sort_by' => ['nullable', 'string', Rule::in([
                'last_name',
                'first_name',
                'member_number',
                'registration_date',
                'created_at',
            ])],
            'sort_order' => ['nullable', 'string', Rule::in(['asc', 'desc'])],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'status.in' => 'Le statut doit être active ou archived.',
            'gender.in' => 'Le sexe doit être male ou female.',
            'group_id.integer' => 'L\'identifiant du groupe doit être un entier.',
            'group_id.exists' => 'Le groupe sélectionné est introuvable.',
            'page.integer' => 'Le numéro de page doit être un entier.',
            'page.min' => 'Le numéro de page doit être au moins 1.',
            'per_page.integer' => 'Le nombre par page doit être un entier.',
            'per_page.min' => 'Le nombre par page doit être au moins 1.',
            'per_page.max' => 'Le nombre par page ne peut pas dépasser 100.',
            'sort_by.in' => 'Le champ de tri est invalide.',
            'sort_order.in' => 'L\'ordre de tri doit être asc ou desc.',
        ];
    }
}

