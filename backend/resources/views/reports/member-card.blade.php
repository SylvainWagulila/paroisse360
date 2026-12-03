@php
    $member = $card['member'];
    $parish = $card['parish'];
    $statusArchived = ($member['status']['code'] ?? null) === 'archived';
    $hasParishContact = $parish['address'] || $parish['phone'] || $parish['email'];
@endphp
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta http-equiv="Content-Type" content="text/html; charset=utf-8">
    <title>Carte de membre</title>
    <style>
        @page {
            margin: 0;
        }

        html,
        body {
            margin: 0;
            padding: 0;
        }

        body {
            font-family: "DejaVu Sans", sans-serif;
            color: #FFFFFF;
            background-color: #16354B;
            font-size: 6pt;
            line-height: 1.25;
        }

        .card {
            width: 242.65pt;
            height: 153.07pt;
            background-color: #16354B;
            position: relative;
            overflow: hidden;
        }

        /* ---------- Bandeau supérieur ---------- */
        .bar {
            width: 100%;
            border-collapse: collapse;
            background-color: #0E2231;
        }

        .bar td {
            padding: 6pt 10pt 5pt 10pt;
            vertical-align: middle;
        }

        .bar-left {
            text-align: left;
        }

        .bar-right {
            text-align: right;
        }

        .brand-logo {
            height: 14pt;
        }

        .parish-mini {
            color: #FFFFFF;
            font-size: 7pt;
            font-weight: bold;
            letter-spacing: 0.3pt;
        }

        .doc-pill {
            display: inline-block;
            background-color: #E2B368;
            color: #122B3C;
            font-size: 4.6pt;
            font-weight: bold;
            text-transform: uppercase;
            letter-spacing: 0.6pt;
            padding: 2.5pt 6pt;
            border-radius: 8pt;
        }

        /* ---------- Corps de la carte ---------- */
        .body-table {
            width: 100%;
            border-collapse: collapse;
        }

        .body-table td {
            vertical-align: top;
            padding: 0;
        }

        .avatar-cell {
            width: 66pt;
            padding: 10pt 0 0 10pt !important;
        }

        .avatar {
            width: 50pt;
            height: 58pt;
            background-color: #234862;
            border: 1pt solid #2B5675;
            border-radius: 6pt;
            text-align: center;
        }

        .initials {
            display: inline-block;
            margin-top: 19pt;
            color: #D6E0EC;
            font-size: 16pt;
            font-weight: bold;
            letter-spacing: 0.5pt;
        }

        .avatar-photo {
            width: 48pt;
            height: 56pt;
        }

        .identity {
            padding: 9pt 10pt 0 7pt !important;
        }

        .eyebrow {
            color: #9BB3C6;
            font-size: 4.4pt;
            font-weight: bold;
            text-transform: uppercase;
            letter-spacing: 0.8pt;
        }

        .name {
            color: #FFFFFF;
            font-size: 9.5pt;
            font-weight: bold;
            line-height: 1.12;
            margin-top: 2pt;
            word-wrap: break-word;
        }

        .id-label {
            color: #6F8B9F;
            font-size: 4.2pt;
            font-weight: bold;
            text-transform: uppercase;
            letter-spacing: 0.6pt;
            margin-top: 6pt;
        }

        .id-value {
            color: #E2B368;
            font-size: 8.5pt;
            font-weight: bold;
            letter-spacing: 0.4pt;
            margin-top: 1pt;
        }

        .badges {
            margin-top: 5pt;
        }

        .badge {
            display: inline-block;
            color: #FFFFFF;
            font-size: 4.4pt;
            font-weight: bold;
            text-transform: uppercase;
            letter-spacing: 0.3pt;
            padding: 2pt 6pt;
            border-radius: 7pt;
        }

        .badge-active {
            background-color: #2E9E66;
        }

        .badge-archived {
            background-color: #63849C;
        }

        /* ---------- Pied de carte ---------- */
        .foot-left {
            position: absolute;
            left: 10pt;
            bottom: 12pt;
        }

        .foot-right {
            position: absolute;
            right: 10pt;
            bottom: 12pt;
            text-align: right;
        }

        .parish-name {
            color: #D6E0EC;
            font-size: 6pt;
            font-weight: bold;
            letter-spacing: 0.2pt;
        }

        .parish-contact {
            color: #9BB3C6;
            font-size: 4.2pt;
            line-height: 1.35;
            margin-top: 1pt;
        }

        .meta-label {
            color: #6F8B9F;
            font-size: 4pt;
            font-weight: bold;
            text-transform: uppercase;
            letter-spacing: 0.5pt;
        }

        .meta-value {
            color: #D6E0EC;
            font-size: 5.2pt;
            font-weight: bold;
            margin-top: 1pt;
        }

        .accent {
            position: absolute;
            left: 0;
            bottom: 0;
            width: 100%;
            height: 3pt;
            background-color: #E2B368;
        }
    </style>
</head>
<body>
    <div class="card">
        <table class="bar">
            <tr>
                <td class="bar-left">
                    @if ($parish['logo'])
                        <img class="brand-logo" src="{{ $parish['logo'] }}" alt="{{ $parish['name'] }}">
                    @else
                        <span class="parish-mini">{{ $parish['name'] }}</span>
                    @endif
                </td>
                <td class="bar-right">
                    <span class="doc-pill">Carte de membre</span>
                </td>
            </tr>
        </table>

        <table class="body-table">
            <tr>
                <td class="avatar-cell">
                    <div class="avatar">
                        @if ($member['photo'])
                            <img class="avatar-photo" src="{{ $member['photo'] }}" alt="Photo de {{ $member['full_name'] }}">
                        @else
                            <span class="initials">{{ $member['initials'] }}</span>
                        @endif
                    </div>
                </td>
                <td class="identity">
                    <div class="eyebrow">Membre de la paroisse</div>
                    <div class="name">{{ $member['full_name'] }}</div>

                    <div class="id-label">Numéro de membre</div>
                    <div class="id-value">{{ $member['member_number'] }}</div>

                    <div class="badges">
                        <span class="badge {{ $statusArchived ? 'badge-archived' : 'badge-active' }}">{{ $member['status']['label'] }}</span>
                    </div>
                </td>
            </tr>
        </table>

        <div class="foot-left">
            <div class="parish-name">{{ $parish['name'] }}</div>
            @if ($hasParishContact)
                <div class="parish-contact">
                    @if ($parish['address'])
                        {{ $parish['address'] }}
                    @endif
                    @if ($parish['phone'])
                        @if ($parish['address']) &middot; @endif
                        Tél. : {{ $parish['phone'] }}
                    @endif
                    @if ($parish['email'])
                        @if ($parish['address'] || $parish['phone']) &middot; @endif
                        {{ $parish['email'] }}
                    @endif
                </div>
            @endif
        </div>

        @if ($member['registration_date'])
            <div class="foot-right">
                <div class="meta-label">Membre depuis</div>
                <div class="meta-value">{{ $member['registration_date'] }}</div>
            </div>
        @endif

        <div class="accent">&nbsp;</div>
    </div>
</body>
</html>
