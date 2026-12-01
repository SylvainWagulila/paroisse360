<?php

namespace App\Http\Requests\Api\V1;

use App\Models\Currency;
use App\Models\Event;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

final class StoreEventRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        if (is_string($this->input('currency_code'))) {
            $this->merge([
                'currency_code' => strtoupper(trim((string) $this->input('currency_code'))),
            ]);
        }
    }

    /**
     * @return array<string, array<int, mixed>>
     */
    public function rules(): array
    {
        return [
            'title' => ['required', 'string', 'max:180'],
            'description' => ['nullable', 'string', 'max:5000'],
            'type' => ['nullable', 'string', 'max:80'],
            'starts_at' => ['required', 'date'],
            'ends_at' => ['nullable', 'date', 'after:starts_at'],
            'location' => ['nullable', 'string', 'max:180'],
            'manager_id' => [
                'nullable',
                'integer',
                Rule::exists('users', 'id')->where('is_active', true),
            ],
            'status' => ['nullable', 'string', Rule::in(Event::NON_CANCELLED_STATUSES)],
            'collection_target' => [
                'nullable',
                'numeric',
                'gt:0',
                'max:9999999999999.99',
                'regex:/^\d{1,13}(\.\d{1,2})?$/',
            ],
            'target_currency_id' => [
                'nullable',
                'integer',
                Rule::exists('currencies', 'id')->where('is_active', true),
            ],
            'currency_code' => [
                'nullable',
                'string',
                'size:3',
                Rule::exists('currencies', 'code')->where('is_active', true),
            ],
        ];
    }

    public function after(): array
    {
        return [
            function (Validator $validator): void {
                $targetCurrencyId = $this->input('target_currency_id');
                $currencyCode = $this->input('currency_code');

                if ($this->filled('collection_target') && ! $this->filled('target_currency_id') && ! $this->filled('currency_code')) {
                    $validator->errors()->add(
                        'target_currency_id',
                        'La devise cible est requise lorsque l\'objectif de collecte est renseigné.'
                    );
                }

                if ($this->filled('target_currency_id') && $this->filled('currency_code') && ! $validator->errors()->has('target_currency_id') && ! $validator->errors()->has('currency_code')) {
                    $currency = Currency::query()->find((int) $targetCurrencyId);

                    if ($currency !== null && $currency->code !== $currencyCode) {
                        $validator->errors()->add(
                            'currency_code',
                            'Le code devise ne correspond pas à la devise cible sélectionnée.'
                        );
                    }
                }
            },
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'title.required' => 'Le titre de l\'événement est requis.',
            'title.max' => 'Le titre ne peut pas dépasser 180 caractères.',
            'description.max' => 'La description ne peut pas dépasser 5000 caractères.',
            'type.max' => 'Le type ne peut pas dépasser 80 caractères.',
            'starts_at.required' => 'La date et heure de début sont requises.',
            'starts_at.date' => 'La date de début est invalide.',
            'ends_at.date' => 'La date de fin est invalide.',
            'ends_at.after' => 'La date de fin doit être postérieure à la date de début.',
            'location.max' => 'Le lieu ne peut pas dépasser 180 caractères.',
            'manager_id.integer' => 'L\'identifiant du responsable doit être un entier.',
            'manager_id.exists' => 'Le responsable sélectionné est introuvable ou inactif.',
            'status.in' => 'Le statut initial doit être planned, in_progress ou finished.',
            'collection_target.numeric' => 'L\'objectif de collecte doit être un nombre valide.',
            'collection_target.gt' => 'L\'objectif de collecte doit être strictement positif.',
            'collection_target.max' => 'L\'objectif de collecte dépasse la capacité autorisée.',
            'collection_target.regex' => 'L\'objectif de collecte doit contenir au maximum 2 décimales.',
            'target_currency_id.integer' => 'L\'identifiant de la devise doit être un entier.',
            'target_currency_id.exists' => 'La devise cible sélectionnée est introuvable ou inactive.',
            'currency_code.size' => 'Le code devise doit comporter exactement 3 caractères.',
            'currency_code.exists' => 'La devise cible sélectionnée est introuvable ou inactive.',
        ];
    }
}

