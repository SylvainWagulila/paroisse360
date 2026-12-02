<?php

namespace App\Http\Requests\Api\V1;

use App\Support\ReportPeriod;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

final class GenerateFinancialReportRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $currencyCode = $this->input('currency_code');

        if (is_string($currencyCode) && trim($currencyCode) !== '') {
            $this->merge(['currency_code' => strtoupper(trim($currencyCode))]);
        }
    }

    /**
     * @return array<string, array<int, mixed>>
     */
    public function rules(): array
    {
        return [
            'start_date' => ['required', 'date_format:Y-m-d'],
            'end_date' => ['required', 'date_format:Y-m-d', 'after_or_equal:start_date'],
            'currency_code' => ['nullable', 'string', 'size:3', 'exists:currencies,code'],
            'include_details' => ['nullable', Rule::in(['true', 'false', '1', '0'])],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'start_date.required' => 'La date de début est obligatoire.',
            'start_date.date_format' => 'La date de début doit respecter le format AAAA-MM-JJ.',
            'end_date.required' => 'La date de fin est obligatoire.',
            'end_date.date_format' => 'La date de fin doit respecter le format AAAA-MM-JJ.',
            'end_date.after_or_equal' => 'La date de fin doit être postérieure ou égale à la date de début.',
            'currency_code.size' => 'Le code devise doit contenir exactement 3 caractères.',
            'currency_code.exists' => 'La devise demandée est introuvable.',
            'include_details.in' => 'Le paramètre include_details doit valoir true, false, 1 ou 0.',
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $validator): void {
            $start = $this->parsedDate('start_date');
            $end = $this->parsedDate('end_date');

            if ($start === null || $end === null || $end->lessThan($start)) {
                return;
            }

            $days = (int) $start->diffInDays($end) + 1;

            if ($days > ReportPeriod::MAX_DAYS) {
                $validator->errors()->add(
                    'end_date',
                    'La période du rapport ne peut pas dépasser '.ReportPeriod::MAX_DAYS.' jours.',
                );
            }
        });
    }

    public function includeDetails(): bool
    {
        return filter_var($this->input('include_details', false), FILTER_VALIDATE_BOOLEAN);
    }

    private function parsedDate(string $key): ?CarbonImmutable
    {
        $value = $this->input($key);

        if (! is_string($value) || preg_match('/^\d{4}-\d{2}-\d{2}$/', $value) !== 1) {
            return null;
        }

        $date = CarbonImmutable::createFromFormat('!Y-m-d', $value, 'UTC');

        return $date === false ? null : $date;
    }
}
