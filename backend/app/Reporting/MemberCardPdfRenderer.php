<?php

namespace App\Reporting;

use Dompdf\Dompdf;
use Dompdf\Options;

/**
 * Rendu PDF de la carte d'identification d'un membre.
 *
 * Le document est généré en mémoire au format carte bancaire (85,6 × 54 mm)
 * puis renvoyé directement au client. Aucun fichier n'est écrit sur le disque
 * et aucun chemin interne du serveur n'est exposé. Les ressources distantes
 * sont désactivées : seules les données de la carte sont rendues.
 */
final class MemberCardPdfRenderer
{
    private const CARD_WIDTH_POINTS = 242.65;

    private const CARD_HEIGHT_POINTS = 153.07;

    /**
     * @param  array<string, mixed>  $card
     */
    public function render(array $card): string
    {
        $options = new Options;
        $options->set('defaultFont', 'DejaVu Sans');
        $options->set('isRemoteEnabled', false);
        $options->set('isHtml5ParserEnabled', true);
        $options->set('isPhpEnabled', false);
        $options->set('isJavascriptEnabled', false);

        $dompdf = new Dompdf($options);
        $dompdf->loadHtml(
            view('reports.member-card', ['card' => $card])->render(),
            'UTF-8',
        );
        $dompdf->setPaper([
            0,
            0,
            self::CARD_WIDTH_POINTS,
            self::CARD_HEIGHT_POINTS,
        ]);
        $dompdf->render();

        return $dompdf->output();
    }
}
