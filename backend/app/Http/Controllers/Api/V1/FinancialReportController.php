<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\GenerateFinancialReportRequest;
use App\Models\ActivityLog;
use App\Reporting\FinancialReportPdfRenderer;
use App\Services\FinancialReportService;
use App\Support\ReportPeriod;
use Illuminate\Http\Response;

final class FinancialReportController extends Controller
{
    public function __construct(
        private readonly FinancialReportService $reportService,
        private readonly FinancialReportPdfRenderer $renderer,
    ) {}

    /**
     * Génère et retourne le rapport financier PDF de la période demandée.
     */
    public function download(GenerateFinancialReportRequest $request): Response
    {
        $user = $request->user();
        $period = ReportPeriod::fromValidated($request->validated());
        $currencyCode = $request->validated('currency_code');
        $includeDetails = $request->includeDetails();

        $report = $this->reportService->build($user, $period, $currencyCode, $includeDetails);
        $pdf = $this->renderer->render($report);
        $filename = $this->filename($period, $currencyCode);

        ActivityLog::query()->create([
            'user_id' => $user->id,
            'action' => 'report.financial.generated',
            'subject_type' => null,
            'subject_id' => null,
            'before' => null,
            'after' => null,
            'metadata' => [
                'period' => [
                    'start' => $period->start->toDateString(),
                    'end' => $period->end->toDateString(),
                ],
                'currency_code' => $currencyCode,
                'include_details' => $includeDetails,
                'filename' => $filename,
            ],
            'ip_address' => $request->ip(),
        ]);

        return response()->make($pdf, 200, [
            'Content-Type' => 'application/pdf',
            'Content-Disposition' => 'attachment; filename="'.$filename.'"',
            'Content-Length' => (string) strlen($pdf),
            'Cache-Control' => 'no-store, no-cache, must-revalidate, private',
            'Pragma' => 'no-cache',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }

    private function filename(ReportPeriod $period, ?string $currencyCode): string
    {
        $parts = [
            'rapport-financier',
            $period->start->format('Y-m-d'),
            $period->end->format('Y-m-d'),
        ];

        if ($currencyCode !== null && $currencyCode !== '') {
            $parts[] = strtoupper($currencyCode);
        }

        return implode('_', $parts).'.pdf';
    }
}
