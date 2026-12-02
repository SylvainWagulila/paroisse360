<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListUsersRequest extends FormRequest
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
            'role' => [
                'nullable',
                'string',
                Rule::exists('roles', 'name')->where('guard_name', 'web'),
            ],
            'is_active' => ['nullable', 'boolean'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
            'sort_by' => ['nullable', 'string', Rule::in([
                'name',
                'username',
                'email',
                'is_active',
                'last_login_at',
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
            'role.exists' => 'Le rôle sélectionné est introuvable.',
            'is_active.boolean' => 'Le filtre d\'activation doit être vrai ou faux.',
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
