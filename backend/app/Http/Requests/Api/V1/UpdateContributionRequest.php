<?php

namespace App\Http\Requests\Api\V1;

use App\Models\Contribution;
use App\Models\Currency;
use App\Models\Event;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Support\Carbon;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

final class UpdateContributionRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $normalized = [];

        if (is_string($this->input('currency_code'))) {
            $normalized['currency_code'] = strtoupper(trim((string) $this->input('currency_code')));
        }

        if (! $this->has('contributed_at') && $this->filled('contribution_date')) {
            $normalized['contributed_at'] = $this->input('contribution_date');
        }

        if ($normalized !== []) {
            $this->merge($normalized);
        }
    }

    /**
     * @return array<string, array<int, mixed>>
     */
    public function rules(): array
    {
        return [
            'member_id' => ['sometimes', 'nullable', 'integer', 'exists:members,id'],
            'category_id' => [
                'sometimes',
                'required',
                'integer',
                Rule::exists('contribution_categories', 'id')->where('is_active', true),
            ],
            'event_id' => ['sometimes', 'nullable', 'integer', 'exists:events,id'],
            'amount' => [
                'sometimes',
                'required',
                'numeric',
                'gt:0',
                'max:9999999999999.99',
                'regex:/^\d{1,13}(\.\d{1,2})?$/',
            ],
            'currency_id' => [
                'sometimes',
                'required',
                'integer',
                Rule::exists('currencies', 'id')->where('is_active', true),
            ],
            'currency_code' => [
                'sometimes',
                'required',
                'string',
                'size:3',
                Rule::exists('currencies', 'code')->where('is_active', true),
            ],
            'contributed_at' => ['sometimes', 'required', 'date'],
            'contribution_date' => ['sometimes', 'date'],
            'payment_method' => ['sometimes', 'required', 'string', Rule::in(Contribution::PAYMENT_METHODS)],
            'notes' => ['sometimes', 'nullable', 'string', 'max:5000'],
            'reference' => ['prohibited'],
            'status' => ['prohibited'],
            'recorded_by' => ['prohibited'],
            'cancelled_at' => ['prohibited'],
            'cancelled_by' => ['prohibited'],
            'cancellation_reason' => ['prohibited'],
        ];
    }

    public function after(): array
    {
        return [
            function (Validator $validator): void {
                $this->validateCurrency($validator);
                $this->validateDateAliases($validator);
                $this->validateEventStatus($validator);
            },
        ];
    }

    private function validateCurrency(Validator $validator): void
    {
        if ($validator->errors()->has('currency_id') || $validator->errors()->has('currency_code')) {
            return;
        }

        if (! $this->filled('currency_id') && ! $this->filled('currency_code')) {
            return;
        }

        if ($this->filled('currency_id') && $this->filled('currency_code')) {
            $currency = Currency::query()->find((int) $this->input('currency_id'));

            if ($currency !== null && $currency->code !== $this->input('currency_code')) {
                $validator->errors()->add(
                    'currency_code',
                    'Le code devise ne correspond pas à la devise sélectionnée.'
                );
            }
        }
    }

    private function validateDateAliases(Validator $validator): void
    {
        if ($validator->errors()->has('contributed_at') || $validator->errors()->has('contribution_date')) {
            return;
        }

        if (! $this->filled('contributed_at') || ! $this->filled('contribution_date')) {
            return;
        }

        $contributedAt = Carbon::parse((string) $this->input('contributed_at'))->utc();
        $contributionDate = Carbon::parse((string) $this->input('contribution_date'))->utc();

        if (! $contributedAt->equalTo($contributionDate)) {
            $validator->errors()->add(
                'contribution_date',
                'Les champs contributed_at et contribution_date doivent désigner la même date.'
            );
        }
    }

    private function validateEventStatus(Validator $validator): void
    {
        if ($validator->errors()->has('event_id') || ! $this->has('event_id') || $this->input('event_id') === null) {
            return;
        }

        $event = Event::query()->find((int) $this->input('event_id'));

        if ($event !== null && $event->status === Event::STATUS_CANCELLED) {
            $validator->errors()->add(
                'event_id',
                'Une contribution ne peut pas être associée à un événement annulé.'
            );
        }
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'member_id.integer' => 'L\'identifiant du fidèle doit être un entier.',
            'member_id.exists' => 'Le fidèle sélectionné est introuvable.',
            'category_id.required' => 'La catégorie de contribution est requise.',
            'category_id.integer' => 'L\'identifiant de la catégorie doit être un entier.',
            'category_id.exists' => 'La catégorie sélectionnée est introuvable ou inactive.',
            'event_id.integer' => 'L\'identifiant de l\'événement doit être un entier.',
            'event_id.exists' => 'L\'événement sélectionné est introuvable.',
            'amount.required' => 'Le montant de la contribution est requis.',
            'amount.numeric' => 'Le montant doit être un nombre valide.',
            'amount.gt' => 'Le montant doit être strictement positif.',
            'amount.max' => 'Le montant dépasse la capacité autorisée.',
            'amount.regex' => 'Le montant doit être positif et contenir au maximum 2 décimales.',
            'currency_id.required' => 'La devise est requise.',
            'currency_id.integer' => 'L\'identifiant de la devise doit être un entier.',
            'currency_id.exists' => 'La devise sélectionnée est introuvable ou inactive.',
            'currency_code.required' => 'La devise est requise.',
            'currency_code.size' => 'Le code devise doit comporter exactement 3 caractères.',
            'currency_code.exists' => 'La devise sélectionnée est introuvable ou inactive.',
            'contributed_at.required' => 'La date de contribution ne peut pas être vide.',
            'contributed_at.date' => 'La date de contribution est invalide.',
            'contribution_date.date' => 'La date de contribution est invalide.',
            'payment_method.required' => 'Le mode de réception est requis.',
            'payment_method.in' => 'Le mode de réception doit être cash, mobile_money, bank_transfer ou other.',
            'notes.max' => 'La note ne peut pas dépasser 5000 caractères.',
            'reference.prohibited' => 'La référence est générée par le système et ne peut pas être modifiée.',
            'status.prohibited' => 'Le statut est géré par le système. Utilisez l\'action d\'annulation.',
            'recorded_by.prohibited' => 'L\'enregistreur est déterminé par le système.',
            'cancelled_at.prohibited' => 'La date d\'annulation est gérée par le système.',
            'cancelled_by.prohibited' => 'L\'auteur de l\'annulation est déterminé par le système.',
            'cancellation_reason.prohibited' => 'Le motif d\'annulation est géré par l\'action d\'annulation.',
        ];
    }
}
