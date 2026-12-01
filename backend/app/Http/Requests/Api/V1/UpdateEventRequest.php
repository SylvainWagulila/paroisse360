<?php

namespace App\Http\Requests\Api\V1;

use App\Models\Currency;
use App\Models\Event;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Support\Carbon;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

final class UpdateEventRequest extends FormRequest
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
        /** @var Event|null $event */
        $event = $this->route('event');
        $currentManagerId = $event?->manager_id;

        return [
            'title' => ['sometimes', 'required', 'string', 'max:180'],
            'description' => ['sometimes', 'nullable', 'string', 'max:5000'],
            'type' => ['sometimes', 'nullable', 'string', 'max:80'],
            'starts_at' => ['sometimes', 'required', 'date'],
            'ends_at' => ['sometimes', 'nullable', 'date'],
            'location' => ['sometimes', 'nullable', 'string', 'max:180'],
            'manager_id' => [
                'sometimes',
                'nullable',
                'integer',
                Rule::exists('users', 'id')->where(function ($query) use ($currentManagerId): void {
                    $query->where('is_active', true);

                    if ($currentManagerId !== null) {
                        $query->orWhere('id', $currentManagerId);
                    }
                }),
            ],
            'status' => ['sometimes', 'required', 'string', Rule::in(Event::NON_CANCELLED_STATUSES)],
            'collection_target' => [
                'sometimes',
                'nullable',
                'numeric',
                'gt:0',
                'max:9999999999999.99',
                'regex:/^\d{1,13}(\.\d{1,2})?$/',
            ],
            'target_currency_id' => [
                'sometimes',
                'nullable',
                'integer',
                Rule::exists('currencies', 'id')->where('is_active', true),
            ],
            'currency_code' => [
                'sometimes',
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
                /** @var Event|null $event */
                $event = $this->route('event');

                if ($event === null) {
                    return;
                }

                $this->validateTemporalOrder($validator, $event);
                $this->validateCurrencyConsistency($validator, $event);
            },
        ];
    }

    private function validateTemporalOrder(Validator $validator, Event $event): void
    {
        if ($validator->errors()->has('starts_at') || $validator->errors()->has('ends_at')) {
            return;
        }

        $effectiveStartsAt = $this->has('starts_at')
            ? Carbon::parse((string) $this->input('starts_at'))->utc()
            : $event->starts_at?->copy()->utc();

        $effectiveEndsAt = $this->has('ends_at')
            ? ($this->input('ends_at') !== null ? Carbon::parse((string) $this->input('ends_at'))->utc() : null)
            : $event->ends_at?->copy()->utc();

        if ($effectiveStartsAt !== null && $effectiveEndsAt !== null && $effectiveEndsAt->lessThanOrEqualTo($effectiveStartsAt)) {
            $field = $this->has('ends_at') ? 'ends_at' : 'starts_at';
            $validator->errors()->add($field, 'La date de fin doit être postérieure à la date de début.');
        }
    }

    private function validateCurrencyConsistency(Validator $validator, Event $event): void
    {
        if ($validator->errors()->has('target_currency_id') || $validator->errors()->has('currency_code')) {
            return;
        }

        if ($this->filled('target_currency_id') && $this->filled('currency_code')) {
            $currency = Currency::query()->find((int) $this->input('target_currency_id'));

            if ($currency !== null && $currency->code !== $this->input('currency_code')) {
                $validator->errors()->add(
                    'currency_code',
                    'Le code devise ne correspond pas à la devise cible sélectionnée.'
                );

                return;
            }
        }

        $effectiveTarget = $this->has('collection_target')
            ? $this->input('collection_target')
            : $event->collection_target;

        if ($effectiveTarget === null) {
            return;
        }

        $hasSubmittedCurrency = $this->filled('target_currency_id') || $this->filled('currency_code');
        $clearedCurrency = ($this->has('target_currency_id') && $this->input('target_currency_id') === null && ! $this->filled('currency_code'))
            || ($this->has('currency_code') && $this->input('currency_code') === null && ! $this->filled('target_currency_id'));

        $effectiveCurrencyPresent = $hasSubmittedCurrency || (! $clearedCurrency && $event->target_currency_id !== null);

        if (! $effectiveCurrencyPresent) {
            $validator->errors()->add(
                'target_currency_id',
                'La devise cible est requise lorsque l\'objectif de collecte est renseigné.'
            );
        }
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
            'location.max' => 'Le lieu ne peut pas dépasser 180 caractères.',
            'manager_id.integer' => 'L\'identifiant du responsable doit être un entier.',
            'manager_id.exists' => 'Le responsable sélectionné est introuvable ou inactif.',
            'status.required' => 'Le statut ne peut pas être vide.',
            'status.in' => 'Le statut doit être planned, in_progress ou finished. Utilisez l\'action d\'annulation pour annuler un événement.',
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

