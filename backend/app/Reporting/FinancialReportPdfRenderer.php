<?php

namespace App\Reporting;

use Dompdf\Dompdf;
use Dompdf\Options;

/**
 * Rendu PDF du rapport financier.
 *
 * Le document est généré en mémoire à partir d'un template Blade puis renvoyé
 * directement au client. Aucun fichier n'est écrit sur le disque et aucun
 * chemin interne du serveur n'est exposé. Les ressources distantes sont
 * désactivées : seules les données du rapport sont rendues.
 */
final class FinancialReportPdfRenderer
{
    /**
     * @param  array<string, mixed>  $report
     */
    public function render(array $report): string
    {
        $options = new Options;
        $options->set('defaultFont', 'DejaVu Sans');
        $options->set('isRemoteEnabled', false);
        $options->set('isHtml5ParserEnabled', true);
        $options->set('isPhpEnabled', false);
        $options->set('isJavascriptEnabled', false);

        $dompdf = new Dompdf($options);
        $dompdf->loadHtml(
            view('reports.financial', ['report' => $report])->render(),
            'UTF-8',
        );
        $dompdf->setPaper('A4', 'portrait');
        $dompdf->render();

        $canvas = $dompdf->getCanvas();
        $canvas->page_text(
            $canvas->get_width() / 2 - 120,
            $canvas->get_height() - 28,
            'Paroisse360 | Page {PAGE_NUM} sur {PAGE_COUNT}',
            'DejaVu Sans',
            7.5,
            [0.45, 0.53, 0.60],
        );

        return $dompdf->output();
    }
}
