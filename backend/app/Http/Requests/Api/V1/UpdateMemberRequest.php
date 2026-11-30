<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class UpdateMemberRequest extends FormRequest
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
            'member_number' => ['prohibited'],
            'status' => ['prohibited'],
            'archived_at' => ['prohibited'],
            'archived_by' => ['prohibited'],
            'last_name' => ['sometimes', 'required', 'string', 'max:100'],
            'post_name' => ['sometimes', 'nullable', 'string', 'max:100'],
            'first_name' => ['sometimes', 'required', 'string', 'max:100'],
            'phone' => ['sometimes', 'nullable', 'string', 'max:30', 'regex:/^\+?[0-9\s\-().]{6,30}$/'],
            'email' => ['sometimes', 'nullable', 'string', 'email', 'max:190'],
            'gender' => ['sometimes', 'nullable', 'string', Rule::in(['male', 'female'])],
            'birth_date' => ['sometimes', 'nullable', 'date', 'before_or_equal:today'],
            'address' => ['sometimes', 'nullable', 'string', 'max:255'],
            'registration_date' => ['sometimes', 'required', 'date', 'before_or_equal:today'],
            'notes' => ['sometimes', 'nullable', 'string', 'max:2000'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'member_number.prohibited' => 'Le numéro de membre ne peut pas être modifié.',
            'status.prohibited' => 'Le statut doit être modifié via les actions d\'archivage ou de restauration.',
            'archived_at.prohibited' => 'La date d\'archivage ne peut pas être modifiée manuellement.',
            'archived_by.prohibited' => 'L\'auteur d\'archivage ne peut pas être modifié manuellement.',
            'last_name.required' => 'Le nom est requis.',
            'first_name.required' => 'Le prénom est requis.',
            'phone.regex' => 'Le numéro de téléphone est invalide.',
            'email.email' => 'L\'adresse email est invalide.',
            'gender.in' => 'Le sexe doit être male ou female.',
            'birth_date.date' => 'La date de naissance est invalide.',
            'birth_date.before_or_equal' => 'La date de naissance ne peut pas être dans le futur.',
            'registration_date.date' => 'La date d\'inscription est invalide.',
            'registration_date.before_or_equal' => 'La date d\'inscription ne peut pas être dans le futur.',
        ];
    }
}

