<?php

namespace App\Http\Requests\Api\V1;

use App\Models\Contribution;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListContributionsRequest extends FormRequest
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
            'search' => ['nullable', 'string', 'max:100'],
            'category_id' => ['nullable', 'integer', 'exists:contribution_categories,id'],
            'member_id' => ['nullable', 'integer', 'exists:members,id'],
            'event_id' => ['nullable', 'integer', 'exists:events,id'],
            'payment_method' => ['nullable', 'string', Rule::in(Contribution::PAYMENT_METHODS)],
            'start_date' => ['nullable', 'date'],
            'end_date' => [
                'nullable',
                'date',
                Rule::when($this->filled('start_date'), ['after_or_equal:start_date']),
            ],
            'currency_code' => ['nullable', 'string', 'size:3', 'exists:currencies,code'],
            'status' => ['nullable', 'string', Rule::in(Contribution::STATUSES)],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
            'sort_by' => ['nullable', 'string', Rule::in([
                'contributed_at',
                'amount',
                'reference',
                'status',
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
            'category_id.integer' => 'L\'identifiant de la catégorie doit être un entier.',
            'category_id.exists' => 'La catégorie sélectionnée est introuvable.',
            'member_id.integer' => 'L\'identifiant du fidèle doit être un entier.',
            'member_id.exists' => 'Le fidèle sélectionné est introuvable.',
            'event_id.integer' => 'L\'identifiant de l\'événement doit être un entier.',
            'event_id.exists' => 'L\'événement sélectionné est introuvable.',
            'payment_method.in' => 'Le mode de réception doit être cash, mobile_money, bank_transfer ou other.',
            'start_date.date' => 'La date de début de période est invalide.',
            'end_date.date' => 'La date de fin de période est invalide.',
            'end_date.after_or_equal' => 'La date de fin de période doit être postérieure ou égale à la date de début.',
            'currency_code.size' => 'Le code devise doit comporter exactement 3 caractères.',
            'currency_code.exists' => 'La devise sélectionnée est introuvable.',
            'status.in' => 'Le statut doit être active ou cancelled.',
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
