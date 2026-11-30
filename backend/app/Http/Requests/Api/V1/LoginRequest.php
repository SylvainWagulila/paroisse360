<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Foundation\Http\FormRequest;

final class LoginRequest extends FormRequest
{
    /**
     * Autoriser l'accès à la requête.
     */
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Règles de validation du formulaire de connexion.
     *
     * @return array<string, array<int, string|string[]>>
     */
    public function rules(): array
    {
        return [
            'email' => [
                'required',
                'string',
                'email',
                'max:190',
            ],
            'password' => [
                'required',
                'string',
                'max:255',
            ],
        ];
    }

    /**
     * Messages de validation en français.
     *
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'email.required' => 'L\'email est requis.',
            'email.email' => 'L\'adresse email est invalide.',
            'password.required' => 'Le mot de passe est requis.',
        ];
    }
}
