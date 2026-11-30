<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class StoreMemberRequest extends FormRequest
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
            'last_name' => ['required', 'string', 'max:100'],
            'post_name' => ['nullable', 'string', 'max:100'],
            'first_name' => ['required', 'string', 'max:100'],
            'phone' => ['nullable', 'string', 'max:30', 'regex:/^\+?[0-9\s\-().]{6,30}$/'],
            'email' => ['nullable', 'string', 'email', 'max:190'],
            'gender' => ['nullable', 'string', Rule::in(['male', 'female'])],
            'birth_date' => ['nullable', 'date', 'before_or_equal:today'],
            'address' => ['nullable', 'string', 'max:255'],
            'registration_date' => ['nullable', 'date', 'before_or_equal:today'],
            'notes' => ['nullable', 'string', 'max:2000'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'last_name.required' => 'Le nom est requis.',
            'last_name.max' => 'Le nom ne peut pas dépasser 100 caractères.',
            'first_name.required' => 'Le prénom est requis.',
            'first_name.max' => 'Le prénom ne peut pas dépasser 100 caractères.',
            'post_name.max' => 'Le postnom ne peut pas dépasser 100 caractères.',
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

