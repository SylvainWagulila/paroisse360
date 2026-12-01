<?php

namespace App\Http\Requests\Api\V1;

use App\Support\DashboardPeriod;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

abstract class DashboardPeriodRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $period = $this->input('period');

        if (! is_string($period) || trim($period) === '') {
            $this->merge([
                'period' => $this->filled('start_date') || $this->filled('end_date')
                    ? DashboardPeriod::KEY_CUSTOM
                    : DashboardPeriod::KEY_CURRENT_MONTH,
            ]);
        }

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
            'period' => ['required', 'string', Rule::in(DashboardPeriod::KEYS)],
            'start_date' => [
                'nullable',
                'date',
                Rule::requiredIf(fn (): bool => $this->input('period') === DashboardPeriod::KEY_CUSTOM),
                'prohibited_unless:period,'.DashboardPeriod::KEY_CUSTOM,
            ],
            'end_date' => [
                'nullable',
                'date',
                Rule::requiredIf(fn (): bool => $this->input('period') === DashboardPeriod::KEY_CUSTOM),
                'prohibited_unless:period,'.DashboardPeriod::KEY_CUSTOM,
                Rule::when($this->filled('start_date'), ['after_or_equal:start_date']),
            ],
            'currency_code' => ['nullable', 'string', 'size:3', 'exists:currencies,code'],
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $validator): void {
            if ($validator->errors()->isNotEmpty()) {
                return;
            }

            if ($this->input('period') !== DashboardPeriod::KEY_CUSTOM) {
                return;
            }

            try {
                $start = DashboardPeriod::parseStart((string) $this->input('start_date'));
                $end = DashboardPeriod::parseEnd((string) $this->input('end_date'));
            } catch (\Throwable) {
                $validator->errors()->add('start_date', 'La période fournie est invalide.');

                return;
            }

            if ($start->greaterThan($end)) {
                $validator->errors()->add(
                    'start_date',
                    'La date de début doit être antérieure ou égale à la date de fin.',
                );

                return;
            }

            if ($start->diffInSeconds($end) > DashboardPeriod::MAX_CUSTOM_PERIOD_SECONDS) {
                $validator->errors()->add(
                    'end_date',
                    'La période personnalisée ne peut pas dépasser 366 jours.',
                );
            }
        });
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'period.required' => 'La période du tableau de bord est obligatoire.',
            'period.in' => 'La période doit être current_month, previous_month, current_year ou custom.',
            'start_date.date' => 'La date de début de période est invalide.',
            'start_date.required' => 'La date de début est obligatoire pour une période personnalisée.',
            'start_date.prohibited_unless' => 'La date de début ne peut être fournie que pour une période personnalisée.',
            'end_date.date' => 'La date de fin de période est invalide.',
            'end_date.required' => 'La date de fin est obligatoire pour une période personnalisée.',
            'end_date.prohibited_unless' => 'La date de fin ne peut être fournie que pour une période personnalisée.',
            'end_date.after_or_equal' => 'La date de fin doit être postérieure ou égale à la date de début.',
            'currency_code.size' => 'Le code devise doit comporter exactement 3 caractères.',
            'currency_code.exists' => 'La devise sélectionnée est introuvable.',
        ];
    }
}
