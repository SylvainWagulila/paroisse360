<?php

namespace App\Http\Requests\Api\V1;

use App\Models\Event;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListEventsRequest extends FormRequest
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
            'status' => ['nullable', 'string', Rule::in(Event::STATUSES)],
            'type' => ['nullable', 'string', 'max:80'],
            'manager_id' => ['nullable', 'integer', 'exists:users,id'],
            'start_date' => ['nullable', 'date'],
            'end_date' => [
                'nullable',
                'date',
                Rule::when($this->filled('start_date'), ['after_or_equal:start_date']),
            ],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
            'sort_by' => ['nullable', 'string', Rule::in([
                'starts_at',
                'ends_at',
                'title',
                'status',
                'type',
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
            'status.in' => 'Le statut doit être planned, in_progress, finished ou cancelled.',
            'type.max' => 'Le type ne peut pas dépasser 80 caractères.',
            'manager_id.integer' => 'L\'identifiant du responsable doit être un entier.',
            'manager_id.exists' => 'Le responsable sélectionné est introuvable.',
            'start_date.date' => 'La date de début de période est invalide.',
            'end_date.date' => 'La date de fin de période est invalide.',
            'end_date.after_or_equal' => 'La date de fin de période doit être postérieure ou égale à la date de début.',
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

