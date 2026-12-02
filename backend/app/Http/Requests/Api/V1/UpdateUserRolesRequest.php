<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class UpdateUserRolesRequest extends FormRequest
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
            'roles' => ['required', 'array', 'min:1'],
            'roles.*' => [
                'required',
                'string',
                'distinct',
                Rule::exists('roles', 'name')->where('guard_name', 'web'),
            ],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'roles.required' => 'Au moins un rôle est requis.',
            'roles.array' => 'Les rôles doivent être fournis sous forme de liste.',
            'roles.min' => 'Au moins un rôle est requis.',
            'roles.*.distinct' => 'Un rôle ne peut être attribué qu\'une seule fois.',
            'roles.*.exists' => 'Le rôle sélectionné est introuvable.',
        ];
    }
}
