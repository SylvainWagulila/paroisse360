<?php

namespace App\Http\Requests\Api\V1;

use App\Models\Currency;
use App\Models\Event;
use App\Models\Expense;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Support\Carbon;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

final class UpdateExpenseRequest extends FormRequest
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

        if (! $this->has('spent_at') && $this->filled('expense_date')) {
            $normalized['spent_at'] = $this->input('expense_date');
        }

        if (! $this->has('description') && $this->filled('notes')) {
            $normalized['description'] = $this->input('notes');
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
            'label' => ['sometimes', 'required', 'string', 'max:180'],
            'category_id' => [
                'sometimes',
                'required',
                'integer',
                Rule::exists('expense_categories', 'id')->where('is_active', true),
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
            'spent_at' => ['sometimes', 'required', 'date'],
            'expense_date' => ['sometimes', 'date'],
            'payment_method' => ['sometimes', 'required', 'string', Rule::in(Expense::PAYMENT_METHODS)],
            'description' => ['sometimes', 'nullable', 'string', 'max:5000'],
            'notes' => ['sometimes', 'nullable', 'string', 'max:5000'],
            'receipt_path' => ['prohibited'],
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
                $this->validateExpenseDateAliases($validator);
                $this->validateDescriptionAlias($validator);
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

    private function validateExpenseDateAliases(Validator $validator): void
    {
        if ($validator->errors()->has('spent_at') || $validator->errors()->has('expense_date')) {
            return;
        }

        if (! $this->filled('spent_at') || ! $this->filled('expense_date')) {
            return;
        }

        $spentAt = Carbon::parse((string) $this->input('spent_at'))->utc();
        $expenseDate = Carbon::parse((string) $this->input('expense_date'))->utc();

        if (! $spentAt->equalTo($expenseDate)) {
            $validator->errors()->add(
                'expense_date',
                'Les champs spent_at et expense_date doivent désigner la même date.'
            );
        }
    }

    private function validateDescriptionAlias(Validator $validator): void
    {
        if ($validator->errors()->has('description') || $validator->errors()->has('notes')) {
            return;
        }

        if (! $this->filled('description') || ! $this->filled('notes')) {
            return;
        }

        if (trim((string) $this->input('description')) !== trim((string) $this->input('notes'))) {
            $validator->errors()->add(
                'notes',
                'Les champs description et notes doivent être identiques lorsqu\'ils sont fournis ensemble.'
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
                'Une dépense ne peut pas être associée à un événement annulé.'
            );
        }
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'label.required' => 'Le libellé de la dépense est requis.',
            'label.max' => 'Le libellé ne peut pas dépasser 180 caractères.',
            'category_id.required' => 'La catégorie de dépense est requise.',
            'category_id.integer' => 'L\'identifiant de la catégorie doit être un entier.',
            'category_id.exists' => 'La catégorie sélectionnée est introuvable ou inactive.',
            'event_id.integer' => 'L\'identifiant de l\'événement doit être un entier.',
            'event_id.exists' => 'L\'événement sélectionné est introuvable.',
            'amount.required' => 'Le montant de la dépense est requis.',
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
            'spent_at.required' => 'La date de la dépense ne peut pas être vide.',
            'spent_at.date' => 'La date de la dépense est invalide.',
            'expense_date.date' => 'La date de la dépense est invalide.',
            'payment_method.required' => 'Le mode de paiement est requis.',
            'payment_method.in' => 'Le mode de paiement doit être cash, mobile_money, bank_transfer ou other.',
            'description.max' => 'La description ne peut pas dépasser 5000 caractères.',
            'notes.max' => 'La note ne peut pas dépasser 5000 caractères.',
            'receipt_path.prohibited' => 'Le justificatif est géré par le système et ne peut pas être fourni via cet endpoint.',
            'reference.prohibited' => 'La référence est générée par le système et ne peut pas être modifiée.',
            'status.prohibited' => 'Le statut est géré par le système. Utilisez l\'action d\'annulation.',
            'recorded_by.prohibited' => 'L\'enregistreur est déterminé par le système.',
            'cancelled_at.prohibited' => 'La date d\'annulation est gérée par le système.',
            'cancelled_by.prohibited' => 'L\'auteur de l\'annulation est déterminé par le système.',
            'cancellation_reason.prohibited' => 'Le motif d\'annulation est géré par l\'action d\'annulation.',
        ];
    }
}
