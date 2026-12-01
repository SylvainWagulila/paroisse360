<?php

namespace App\Http\Requests\Api\V1;

use Illuminate\Validation\Rule;

final class DashboardChartsRequest extends DashboardPeriodRequest
{
    /**
     * @return array<string, array<int, mixed>>
     */
    public function rules(): array
    {
        return [
            ...parent::rules(),
            'group_by' => ['nullable', 'string', Rule::in(['day', 'month', 'year'])],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            ...parent::messages(),
            'group_by.in' => 'Le regroupement doit être day, month ou year.',
        ];
    }
}
