@php
    $member = $card['member'];
    $parish = $card['parish'];
    $verification = $card['verification'];
    $statusArchived = ($member['status']['code'] ?? null) === 'archived';
    $hasParishContact = $parish['address'] || $parish['phone'] || $parish['email'];

    $logoData = static function (string $file): ?string {
        $path = public_path($file);

        if (! is_file($path) || ! is_readable($path)) {
            return null;
        }

        $content = @file_get_contents($path);

        return $content === false ? null : 'data:image/png;base64,'.base64_encode($content);
    };

    $logoDark = $logoData('logo.png');
@endphp
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta http-equiv="Content-Type" content="text/html; charset=utf-8">
    <title>Carte de membre</title>
    <style>
        @page {
            size: 242.65pt 153pt;
            margin: 0;
        }

        html,
        body {
            margin: 0;
            padding: 0;
        }

        body {
            font-family: "DejaVu Sans", sans-serif;
            color: #122B3C;
            margin: 0;
            padding: 0;
        }

        .side {
            position: relative;
            width: 85.6mm;
            height: 53.6mm;
            overflow: hidden;
        }

        .recto {
            background-color: #16354B;
            page-break-after: always;
        }

        .verso {
            background-color: #DCE3EC;
        }

        /* ================= RECTO ================= */
        .orbit {
            position: absolute;
            top: -24mm;
            right: -20mm;
            width: 58mm;
            height: 58mm;
            border: 1.4mm solid #1E4660;
            border-radius: 29mm;
        }

        .orbit-dot {
            position: absolute;
            top: 32.3mm;
            right: 4.9mm;
            width: 3.2mm;
            height: 3.2mm;
            background-color: #E2B368;
            border-radius: 1.6mm;
        }

        .top {
            position: absolute;
            top: 3mm;
            left: 5mm;
            width: 75.6mm;
            border-collapse: collapse;
        }

        .top td {
            padding: 0;
            vertical-align: middle;
        }

        .logo {
            height: 12mm;
            margin-left: -3.1mm;
        }

        .status {
            display: inline-block;
            font-size: 6.2pt;
            font-weight: bold;
            text-transform: uppercase;
            letter-spacing: 0.5pt;
            padding: 1.1mm 3mm;
            border-radius: 4mm;
        }

        .status.active {
            background-color: #D6EFE2;
            color: #2E9E66;
        }

        .status.archived {
            background-color: #D9EAF7;
            color: #2B709E;
        }

        .right {
            text-align: right;
        }

        .identity {
            position: absolute;
            top: 16.2mm;
            left: 5mm;
            width: 75.6mm;
            border-collapse: collapse;
        }

        .identity td {
            padding: 0;
            vertical-align: middle;
        }

        .avatar-cell {
            width: 23mm;
        }

        .avatar {
            width: 19mm;
            height: 19mm;
            border-radius: 5mm;
            border: 0.35mm solid #FFFFFF;
            background-color: #265372;
            overflow: hidden;
            text-align: center;
        }

        .avatar-photo {
            display: block;
            margin: 0 auto;
            width: 19mm;
            height: 19mm;
            max-width: 19mm;
            max-height: 19mm;
        }

        .initials {
            display: inline-block;
            color: #FFFFFF;
            font-size: 15pt;
            font-weight: bold;
            text-align: center;
            line-height: 18.3mm;
        }

        .kicker {
            color: #E2B368;
            font-size: 5.6pt;
            font-weight: bold;
            text-transform: uppercase;
            letter-spacing: 1pt;
        }

        .name {
            color: #FFFFFF;
            font-size: 12pt;
            font-weight: bold;
            line-height: 1.15;
            letter-spacing: -0.2pt;
            margin-top: 1.4mm;
            word-wrap: break-word;
        }

        .parish-line {
            color: #9BB3C6;
            font-size: 6.2pt;
            margin-top: 1.6mm;
        }

        .sheet {
            position: absolute;
            top: 38.4mm;
            left: 0;
            width: 85.6mm;
            height: 15.2mm;
            background-color: #DCE3EC;
            border-top-left-radius: 4mm;
            border-top-right-radius: 4mm;
        }

        .fields {
            position: absolute;
            top: 4.2mm;
            left: 5mm;
            width: 75.6mm;
            border-collapse: collapse;
        }

        .fields td {
            padding: 0;
            vertical-align: top;
        }

        .field-label {
            color: #7E8F9F;
            font-size: 5pt;
            text-transform: uppercase;
            letter-spacing: 0.5pt;
        }

        .field-value {
            color: #122B3C;
            font-size: 7pt;
            font-weight: bold;
            margin-top: 0.9mm;
        }

        /* ================= VERSO ================= */
        .v-head {
            position: absolute;
            top: 0;
            left: 0;
            width: 85.6mm;
            height: 14.5mm;
            background-color: #16354B;
        }

        .v-head table {
            position: absolute;
            top: 2.2mm;
            left: 5mm;
            width: 75.6mm;
            border-collapse: collapse;
        }

        .v-head td {
            padding: 0;
            vertical-align: middle;
        }

        .v-parish {
            color: #FFFFFF;
            font-size: 8.6pt;
            font-weight: bold;
            line-height: 1.15;
            margin-top: 1mm;
        }

        .v-logo {
            height: 9.5mm;
        }

        .v-body {
            position: absolute;
            top: 17mm;
            left: 5mm;
            width: 75.6mm;
            border-collapse: collapse;
        }

        .v-body td {
            padding: 0;
            vertical-align: top;
        }

        .contact {
            color: #526677;
            font-size: 6pt;
            line-height: 1.5;
        }

        .contact b {
            color: #122B3C;
        }

        .notice {
            color: #7E8F9F;
            font-size: 5.2pt;
            line-height: 1.5;
            margin-top: 1.6mm;
            width: 52mm;
        }

        .sign-block {
            position: absolute;
            left: 5mm;
            bottom: 9.2mm;
            width: 38mm;
        }

        .sign-line {
            width: 38mm;
            height: 4mm;
            border-bottom: 0.25mm solid #7E8F9F;
        }

        .sign-label {
            color: #7E8F9F;
            font-size: 4.8pt;
            text-transform: uppercase;
            letter-spacing: 0.5pt;
            margin-top: 0.8mm;
        }

        .qr-box {
            width: 19mm;
            height: 19mm;
            background-color: #FFFFFF;
            border-radius: 3mm;
            padding: 1.2mm;
        }

        .qr-box img {
            width: 19mm;
            height: 19mm;
        }

        .qr-caption {
            color: #7E8F9F;
            font-size: 4.4pt;
            text-transform: uppercase;
            letter-spacing: 0.3pt;
            text-align: center;
            margin-top: 1mm;
            width: 21.4mm;
        }

        .v-foot {
            position: absolute;
            left: 5mm;
            bottom: 2.2mm;
            width: 75.6mm;
            border-top: 0.25mm solid #C2CDD9;
            padding-top: 0.8mm;
        }

        .v-foot table {
            width: 75.6mm;
            border-collapse: collapse;
        }

        .v-foot td {
            padding: 0;
            vertical-align: middle;
            color: #7E8F9F;
            font-size: 5.2pt;
        }

        .v-bar {
            position: absolute;
            left: 0;
            bottom: 0;
            width: 85.6mm;
            height: 1.2mm;
            background-color: #E2B368;
        }
    </style>
</head>
<body>
    {{-- ===================== RECTO ===================== --}}
    <div class="side recto">
        <div class="orbit"></div>
        <div class="orbit-dot"></div>

        <table class="top">
            <tr>
                <td>
                    @if ($logoDark)
                        <img class="logo" src="{{ $logoDark }}" alt="">
                    @endif
                </td>
                <td class="right">
                    <span class="status {{ $statusArchived ? 'archived' : 'active' }}">{{ $member['status']['label'] }}</span>
                </td>
            </tr>
        </table>

        <table class="identity">
            <tr>
                <td class="avatar-cell">
                    <div class="avatar">
                        @if ($member['photo'])
                            <img
                                class="avatar-photo"
                                src="{{ $member['photo'] }}"
                                alt="Photo de {{ $member['full_name'] }}"
                                @if ($member['photo_width'] && $member['photo_height'])
                                    style="width: {{ $member['photo_width'] }}pt; height: {{ $member['photo_height'] }}pt;"
                                @endif
                            >
                        @else
                            <span class="initials">{{ $member['initials'] }}</span>
                        @endif
                    </div>
                </td>
                <td>
                    <div class="kicker">Carte de membre</div>
                    <div class="name">{{ $member['full_name'] }}</div>
                    <div class="parish-line">{{ $parish['name'] }}</div>
                </td>
            </tr>
        </table>

        <div class="sheet">
            <table class="fields">
                <tr>
                    <td style="width: 50%;">
                        <div class="field-label">Numéro de membre</div>
                        <div class="field-value">{{ $member['member_number'] }}</div>
                    </td>
                    <td style="width: 50%;">
                        @if ($member['registration_date'])
                            <div class="field-label">Membre depuis</div>
                            <div class="field-value">{{ $member['registration_date'] }}</div>
                        @endif
                    </td>
                </tr>
            </table>
        </div>
    </div>

    {{-- ===================== VERSO ===================== --}}
    <div class="side verso">
        <div class="v-head">
            <table>
                <tr>
                    <td>
                        <div class="kicker">Carte émise par</div>
                        <div class="v-parish">{{ $parish['name'] }}</div>
                    </td>
                    <td class="right">
                        @if ($parish['logo'])
                            <img class="v-logo" src="{{ $parish['logo'] }}" alt="{{ $parish['name'] }}">
                        @endif
                    </td>
                </tr>
            </table>
        </div>

        <table class="v-body">
            <tr>
                <td>
                    @if ($hasParishContact)
                        <div class="contact">
                            @if ($parish['address'])
                                {{ $parish['address'] }}<br>
                            @endif
                            @if ($parish['phone'])
                                <b>Tél. :</b> {{ $parish['phone'] }}<br>
                            @endif
                            @if ($parish['email'])
                                {{ $parish['email'] }}
                            @endif
                        </div>
                    @endif
                    <div class="notice">
                        Cette carte est strictement personnelle. En cas de perte ou de vol,
                        merci de le signaler au secrétariat de la paroisse.
                    </div>
                </td>
                <td style="width: 23mm; text-align: right;">
                    @if ($verification['qr'])
                        <div class="qr-box"><img src="{{ $verification['qr'] }}" alt="QR code de vérification de la carte"></div>
                        <div class="qr-caption">Scanner pour vérifier</div>
                    @endif
                </td>
            </tr>
        </table>

        <div class="sign-block">
            <div class="sign-line">&nbsp;</div>
            <div class="sign-label">Signature du titulaire</div>
        </div>

        <div class="v-foot">
            <table>
                <tr>
                    <td>{{ $parish['name'] }}</td>
                    <td class="right">{{ $member['member_number'] }}</td>
                </tr>
            </table>
        </div>
        <div class="v-bar">&nbsp;</div>
    </div>
</body>
</html>