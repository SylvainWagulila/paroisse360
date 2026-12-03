<?php

namespace App\Reporting;

use Endroid\QrCode\Encoding\Encoding;
use Endroid\QrCode\ErrorCorrectionLevel;
use Endroid\QrCode\QrCode;
use Endroid\QrCode\RoundBlockSizeMode;
use Endroid\QrCode\Writer\PngWriter;

/**
 * Génère localement le QR code de vérification sous forme de PNG en data URI.
 *
 * Le QR code est produit sans service externe et avec une correction d'erreur
 * moyenne, adaptée à une impression sur une carte plastique.
 */
final class MemberCardQrCode
{
    private const SIZE_PIXELS = 360;

    private const MARGIN_PIXELS = 36;

    public function dataUri(string $verificationUrl): string
    {
        $qrCode = new QrCode(
            data: $verificationUrl,
            encoding: new Encoding('UTF-8'),
            errorCorrectionLevel: ErrorCorrectionLevel::Medium,
            size: self::SIZE_PIXELS,
            margin: self::MARGIN_PIXELS,
            roundBlockSizeMode: RoundBlockSizeMode::Margin,
        );

        $result = (new PngWriter)->write($qrCode, options: [
            PngWriter::WRITER_OPTION_COMPRESSION_LEVEL => 9,
            PngWriter::WRITER_OPTION_NUMBER_OF_COLORS => 2,
        ]);

        return $result->getDataUri();
    }
}
