@php
    $money = static function (?string $amount): string {
        $value = $amount === null || $amount === '' ? '0.00' : $amount;
        $negative = str_starts_with($value, '-');

        if ($negative) {
            $value = substr($value, 1);
        }

        $parts = explode('.', $value, 2);
        $integer = $parts[0] === '' ? '0' : $parts[0];
        $decimals = $parts[1] ?? '00';
        $integer = preg_replace('/\B(?=(\d{3})+(?!\d))/', ' ', $integer) ?? $integer;

        return ($negative ? '-' : '').$integer.','.str_pad(substr($decimals, 0, 2), 2, '0');
    };

    $paymentLabels = [
        'cash' => 'Espèces',
        'mobile_money' => 'Mobile Money',
        'bank_transfer' => 'Virement bancaire',
        'other' => 'Autre',
    ];

    $payment = static fn (?string $method): string => $paymentLabels[$method] ?? ($method !== null && $method !== '' ? $method : '—');

    // Logos de l'application (dossier public/). Intégrés en base64 pour que le PDF
    // n'ait besoin d'aucun accès réseau ni d'option "remote". Si un fichier est
    // absent, le rapport s'affiche sans logo, sans erreur.
    $logoData = static function (string $file): ?string {
        $path = public_path($file);

        if (! is_file($path) || ! is_readable($path)) {
            return null;
        }

        $content = @file_get_contents($path);

        return $content === false ? null : 'data:image/png;base64,'.base64_encode($content);
    };

    $logoDark = $logoData('logo.png');
    $logoLight = $logoData('logo_light.png');
@endphp
<!DOCTYPE html>
<html lang="fr">
<head>
    <meta http-equiv="Content-Type" content="text/html; charset=utf-8">
    <title>Rapport financier</title>
    <style>
        @page {
            margin: 34px 36px 62px 36px;
        }

        body {
            font-family: "DejaVu Sans", sans-serif;
            color: #122B3C;
            font-size: 9pt;
            line-height: 1.4;
            margin: 0;
        }

        /* ---------- En-tête de marque ---------- */
        .header {
            background-color: #16354B;
            color: #FFFFFF;
            padding: 16px 22px 18px 22px;
            border-radius: 14px;
        }

        .header-table {
            width: 100%;
            border-collapse: collapse;
        }

        .header-table td {
            vertical-align: middle;
            padding: 0;
        }

        .brand-logo {
            height: 46px;
            margin-left: -8px;
        }

        .brand-text {
            color: #FFFFFF;
            font-size: 14pt;
            font-weight: bold;
        }

        .report-pill {
            display: inline-block;
            background-color: #E2B368;
            color: #122B3C;
            font-size: 7pt;
            font-weight: bold;
            text-transform: uppercase;
            letter-spacing: 0.8pt;
            padding: 5px 12px;
            border-radius: 12px;
        }

        .header-divider {
            height: 1px;
            background-color: #2B5675;
            margin: 12px 0 14px 0;
            font-size: 1px;
            line-height: 1px;
        }

        .parish-name {
            font-size: 19pt;
            font-weight: bold;
            letter-spacing: -0.3pt;
            color: #FFFFFF;
        }

        .parish-meta {
            color: #9BB3C6;
            font-size: 7.5pt;
            line-height: 1.6;
            margin-top: 5px;
        }

        .report-subtitle {
            color: #D6E0EC;
            font-size: 8pt;
            margin-top: 8px;
        }

        .accent-bar {
            width: 44px;
            height: 3px;
            background-color: #E2B368;
            border-radius: 2px;
            margin-top: 10px;
            font-size: 1px;
            line-height: 1px;
        }

        /* ---------- Bandeau d'informations ---------- */
        .meta-box {
            background-color: #E8EDF4;
            border: 1px solid #CBD5E1;
            border-radius: 12px;
            margin-top: 12px;
        }

        .meta-table {
            width: 100%;
            border-collapse: collapse;
        }

        .meta-table td {
            padding: 9px 14px;
            vertical-align: top;
        }

        .meta-table td.sep {
            border-left: 1px solid #CBD5E1;
        }

        .meta-label {
            color: #7E8F9F;
            font-size: 6.5pt;
            text-transform: uppercase;
            letter-spacing: 0.5pt;
        }

        .meta-value {
            color: #122B3C;
            font-size: 9pt;
            font-weight: bold;
            margin-top: 3px;
        }

        /* ---------- Section devise ---------- */
        .currency-section {
            margin-top: 20px;
        }

        .currency-head {
            width: 100%;
            border-collapse: collapse;
            margin-bottom: 12px;
        }

        .currency-head td {
            vertical-align: middle;
            padding: 0;
        }

        .currency-badge {
            width: 46px;
            background-color: #16354B;
            color: #FFFFFF;
            font-size: 9pt;
            font-weight: bold;
            text-align: center;
            padding: 11px 0;
            border-radius: 12px;
        }

        .currency-code {
            color: #16354B;
            font-size: 13pt;
            font-weight: bold;
        }

        .currency-name {
            color: #526677;
            font-size: 8pt;
            margin-top: 1px;
        }

        /* ---------- Cartes de synthèse ---------- */
        .summary-table {
            width: 100%;
            border-collapse: collapse;
        }

        .summary-table td {
            width: 33.33%;
            padding: 0 4px;
            vertical-align: top;
        }

        .summary-table td:first-child {
            padding-left: 0;
        }

        .summary-table td:last-child {
            padding-right: 0;
        }

        .summary-card {
            padding: 12px 14px;
            border-radius: 12px;
            border: 1px solid #C2CDD9;
            background-color: #F4F7FA;
        }

        .summary-card.income {
            border-top: 3px solid #2E9E66;
        }

        .summary-card.expense {
            border-top: 3px solid #D9534F;
        }

        .summary-card.balance {
            background-color: #16354B;
            border: 1px solid #16354B;
            border-top: 3px solid #E2B368;
        }

        .summary-label {
            color: #7E8F9F;
            font-size: 6.8pt;
            font-weight: bold;
            text-transform: uppercase;
            letter-spacing: 0.5pt;
        }

        .summary-card.balance .summary-label {
            color: #9BB3C6;
        }

        .summary-label .arrow {
            font-size: 9pt;
        }

        .summary-label .arrow.in {
            color: #2E9E66;
        }

        .summary-label .arrow.out {
            color: #D9534F;
        }

        .summary-value {
            color: #122B3C;
            font-size: 14pt;
            font-weight: bold;
            letter-spacing: -0.2pt;
            margin-top: 6px;
        }

        .summary-value .cur {
            font-size: 8pt;
            font-weight: bold;
            letter-spacing: 0;
            color: #7E8F9F;
        }

        .summary-value.income {
            color: #2E9E66;
        }

        .summary-value.expense {
            color: #D9534F;
        }

        .summary-card.balance .summary-value {
            color: #FFFFFF;
        }

        .summary-card.balance .summary-value .cur {
            color: #9BB3C6;
        }

        .summary-card.balance .summary-value.negative,
        .summary-card.balance .summary-value.negative .cur {
            color: #F07167;
        }

        .summary-note {
            color: #526677;
            font-size: 7pt;
            margin-top: 4px;
        }

        .summary-card.balance .summary-note {
            color: #9BB3C6;
        }

        /* ---------- Titres de sections ---------- */
        .section-title {
            color: #16354B;
            font-size: 10pt;
            font-weight: bold;
            margin: 20px 0 8px 0;
            padding-bottom: 5px;
            border-bottom: 1px solid #CBD5E1;
        }

        .section-title .arrow {
            font-size: 11pt;
        }

        .section-title .arrow.in {
            color: #2E9E66;
        }

        .section-title .arrow.out {
            color: #D9534F;
        }

        .section-subtitle {
            color: #16354B;
            font-size: 8pt;
            font-weight: bold;
            margin: 14px 0 6px 0;
        }

        .section-subtitle .arrow.in {
            color: #2E9E66;
        }

        .section-subtitle .arrow.out {
            color: #D9534F;
        }

        /* ---------- Tableaux ---------- */
        table.data {
            width: 100%;
            border-collapse: separate;
            border-spacing: 0;
        }

        table.data thead {
            display: table-header-group;
        }

        table.data tr {
            page-break-inside: avoid;
        }

        table.data th {
            background-color: #16354B;
            color: #FFFFFF;
            font-size: 6.8pt;
            font-weight: bold;
            text-transform: uppercase;
            letter-spacing: 0.4pt;
            text-align: left;
            padding: 8px 9px;
        }

        table.data th:first-child {
            border-top-left-radius: 8px;
        }

        table.data th:last-child {
            border-top-right-radius: 8px;
        }

        table.data td {
            border-bottom: 1px solid #E1E7EE;
            color: #122B3C;
            font-size: 8pt;
            padding: 7px 9px;
            vertical-align: top;
        }

        table.data tr.alt td {
            background-color: #F4F7FA;
        }

        table.data tr.total-row td {
            background-color: #E8EDF4;
            border-top: 1.5px solid #16354B;
            border-bottom: 0;
            color: #16354B;
            font-weight: bold;
        }

        table.data tr.total-row td:first-child {
            border-bottom-left-radius: 8px;
        }

        table.data tr.total-row td:last-child {
            border-bottom-right-radius: 8px;
        }

        .amount {
            text-align: right;
            white-space: nowrap;
            font-weight: bold;
        }

        th.amount {
            text-align: right;
        }

        .muted {
            color: #7E8F9F;
        }

        .empty {
            background-color: #F4F7FA;
            border: 1px dashed #C2CDD9;
            border-radius: 10px;
            color: #526677;
            font-size: 8pt;
            padding: 11px 14px;
            margin-top: 8px;
        }

        .details-table th,
        .details-table td {
            font-size: 6.8pt;
            padding: 5px 6px;
        }

        .details-table th {
            background-color: #265372;
        }

        /* ---------- Pied de document ---------- */
        .footer-note {
            background-color: #F4F7FA;
            border: 1px solid #E1E7EE;
            border-left: 3px solid #E2B368;
            border-radius: 8px;
            color: #526677;
            font-size: 6.8pt;
            margin-top: 22px;
            padding: 9px 12px;
            line-height: 1.6;
        }

        .page-footer {
            position: fixed;
            left: 0;
            right: 0;
            bottom: -44px;
            height: 28px;
            border-top: 1px solid #CBD5E1;
            padding-top: 6px;
        }

        .page-footer table {
            width: 100%;
            border-collapse: collapse;
        }

        .page-footer td {
            padding: 0;
            vertical-align: middle;
            color: #7E8F9F;
            font-size: 6.8pt;
        }

        .page-footer td.right {
            text-align: right;
        }

        .footer-logo {
            height: 22px;
            margin-left: -4px;
        }

        .pagenum:before {
            content: "Page " counter(page);
        }
    </style>
</head>
<body>
    <div class="page-footer">
        <table>
            <tr>
                <td>
                    @if ($logoLight)
                        <img class="footer-logo" src="{{ $logoLight }}" alt="Paroisse360">
                    @else
                        Paroisse360
                    @endif
                </td>
                <td class="right">
                    {{ $report['parish']['name'] }} &nbsp;&middot;&nbsp; Rapport financier &nbsp;&middot;&nbsp; <span class="pagenum"></span>
                </td>
            </tr>
        </table>
    </div>

    <div class="header">
        <table class="header-table">
            <tr>
                <td>
                    @if ($logoDark)
                        <img class="brand-logo" src="{{ $logoDark }}" alt="Paroisse360">
                    @else
                        <div class="brand-text">Paroisse360</div>
                    @endif
                </td>
                <td style="text-align: right;">
                    <span class="report-pill">Rapport financier</span>
                </td>
            </tr>
        </table>

        <div class="header-divider">&nbsp;</div>

        <div class="parish-name">{{ $report['parish']['name'] }}</div>
        @if ($report['parish']['address'] || $report['parish']['phone'] || $report['parish']['email'])
            <div class="parish-meta">
                @if ($report['parish']['address'])
                    {{ $report['parish']['address'] }}<br>
                @endif
                @if ($report['parish']['phone'])
                    Tél. : {{ $report['parish']['phone'] }}
                    @if ($report['parish']['email'])
                        &nbsp;|&nbsp;
                    @endif
                @endif
                @if ($report['parish']['email'])
                    {{ $report['parish']['email'] }}
                @endif
            </div>
        @endif
        <div class="report-subtitle">Recettes, dépenses et solde de la période</div>
        <div class="accent-bar">&nbsp;</div>
    </div>

    <div class="meta-box">
        <table class="meta-table">
            <tr>
                <td style="width: 40%;">
                    <div class="meta-label">Période couverte</div>
                    <div class="meta-value">{{ $report['period']['label'] }}</div>
                </td>
                <td class="sep" style="width: 30%;">
                    <div class="meta-label">Généré le</div>
                    <div class="meta-value">{{ $report['generated_at_label'] }}</div>
                </td>
                <td class="sep" style="width: 30%;">
                    <div class="meta-label">Généré par</div>
                    <div class="meta-value">{{ $report['generated_by']['name'] }}</div>
                    @if ($report['generated_by']['username'])
                        <div class="meta-label" style="margin-top: 2px;">{{ $report['generated_by']['username'] }}</div>
                    @endif
                </td>
            </tr>
        </table>
    </div>

    @forelse ($report['currencies'] as $section)
        @php($currency = $section['currency'])

        <div class="currency-section" @if (! $loop->first) style="page-break-before: always;" @endif>
            <table class="currency-head">
                <tr>
                    <td style="width: 46px;">
                        <div class="currency-badge">{{ $currency['code'] }}</div>
                    </td>
                    <td style="padding-left: 12px;">
                        <div class="currency-code">Devise : {{ $currency['code'] }}</div>
                        <div class="currency-name">{{ $currency['name'] }} — montants exprimés en {{ $currency['code'] }}</div>
                    </td>
                </tr>
            </table>

            <table class="summary-table">
                <tr>
                    <td>
                        <div class="summary-card income">
                            <div class="summary-label"><span class="arrow in">&#8601;</span> Total des recettes</div>
                            <div class="summary-value income">{{ $money($section['contributions']['total']) }} <span class="cur">{{ $currency['code'] }}</span></div>
                            <div class="summary-note">{{ $section['contributions']['count'] }} opération(s) active(s)</div>
                        </div>
                    </td>
                    <td>
                        <div class="summary-card expense">
                            <div class="summary-label"><span class="arrow out">&#8599;</span> Total des dépenses</div>
                            <div class="summary-value expense">{{ $money($section['expenses']['total']) }} <span class="cur">{{ $currency['code'] }}</span></div>
                            <div class="summary-note">{{ $section['expenses']['count'] }} opération(s) active(s)</div>
                        </div>
                    </td>
                    <td>
                        <div class="summary-card balance">
                            <div class="summary-label">Solde de la période</div>
                            <div class="summary-value @if (str_starts_with($section['balance'], '-')) negative @endif">{{ $money($section['balance']) }} <span class="cur">{{ $currency['code'] }}</span></div>
                            <div class="summary-note">Recettes moins dépenses</div>
                        </div>
                    </td>
                </tr>
            </table>

            @if (! $section['has_data'])
                <div class="empty">Aucune opération active enregistrée pour cette devise sur la période sélectionnée.</div>
            @endif

            <div class="section-title"><span class="arrow in">&#8601;</span> Répartition des recettes par catégorie</div>
            @if ($section['contributions']['by_category'] !== [])
                <table class="data">
                    <thead>
                        <tr>
                            <th style="width: 55%;">Catégorie</th>
                            <th style="width: 20%;">Opérations</th>
                            <th class="amount" style="width: 25%;">Montant ({{ $currency['code'] }})</th>
                        </tr>
                    </thead>
                    <tbody>
                        @foreach ($section['contributions']['by_category'] as $category)
                            <tr class="{{ $loop->even ? 'alt' : '' }}">
                                <td>{{ $category['name'] }}</td>
                                <td>{{ $category['count'] }}</td>
                                <td class="amount">{{ $money($category['total']) }}</td>
                            </tr>
                        @endforeach
                        <tr class="total-row">
                            <td>Total des recettes</td>
                            <td>{{ $section['contributions']['count'] }}</td>
                            <td class="amount">{{ $money($section['contributions']['total']) }}</td>
                        </tr>
                    </tbody>
                </table>
            @else
                <div class="empty">Aucune recette active sur la période.</div>
            @endif

            <div class="section-title"><span class="arrow out">&#8599;</span> Répartition des dépenses par catégorie</div>
            @if ($section['expenses']['by_category'] !== [])
                <table class="data">
                    <thead>
                        <tr>
                            <th style="width: 55%;">Catégorie</th>
                            <th style="width: 20%;">Opérations</th>
                            <th class="amount" style="width: 25%;">Montant ({{ $currency['code'] }})</th>
                        </tr>
                    </thead>
                    <tbody>
                        @foreach ($section['expenses']['by_category'] as $category)
                            <tr class="{{ $loop->even ? 'alt' : '' }}">
                                <td>{{ $category['name'] }}</td>
                                <td>{{ $category['count'] }}</td>
                                <td class="amount">{{ $money($category['total']) }}</td>
                            </tr>
                        @endforeach
                        <tr class="total-row">
                            <td>Total des dépenses</td>
                            <td>{{ $section['expenses']['count'] }}</td>
                            <td class="amount">{{ $money($section['expenses']['total']) }}</td>
                        </tr>
                    </tbody>
                </table>
            @else
                <div class="empty">Aucune dépense active sur la période.</div>
            @endif

            @if ($report['include_details'])
                <div class="section-title">Détail des opérations</div>

                <div class="section-subtitle"><span class="arrow in">&#8601;</span> Recettes ({{ count($section['details']['contributions']) }})</div>
                @if ($section['details']['contributions'] !== [])
                    <table class="data details-table">
                        <thead>
                            <tr>
                                <th style="width: 12%;">Date</th>
                                <th style="width: 18%;">Référence</th>
                                <th style="width: 18%;">Catégorie</th>
                                <th style="width: 24%;">Fidèle</th>
                                <th style="width: 14%;">Mode</th>
                                <th class="amount" style="width: 14%;">Montant</th>
                            </tr>
                        </thead>
                        <tbody>
                            @foreach ($section['details']['contributions'] as $contribution)
                                <tr class="{{ $loop->even ? 'alt' : '' }}">
                                    <td>{{ $contribution['date'] }}</td>
                                    <td class="muted">{{ $contribution['reference'] }}</td>
                                    <td>{{ $contribution['category'] ?? '—' }}</td>
                                    <td>{{ $contribution['designation'] ?? 'Anonyme' }}</td>
                                    <td>{{ $payment($contribution['payment_method']) }}</td>
                                    <td class="amount">{{ $money($contribution['amount']) }}</td>
                                </tr>
                            @endforeach
                        </tbody>
                    </table>
                @else
                    <div class="empty">Aucune recette détaillée sur la période.</div>
                @endif

                <div class="section-subtitle"><span class="arrow out">&#8599;</span> Dépenses ({{ count($section['details']['expenses']) }})</div>
                @if ($section['details']['expenses'] !== [])
                    <table class="data details-table">
                        <thead>
                            <tr>
                                <th style="width: 12%;">Date</th>
                                <th style="width: 18%;">Référence</th>
                                <th style="width: 18%;">Catégorie</th>
                                <th style="width: 24%;">Libellé</th>
                                <th style="width: 14%;">Mode</th>
                                <th class="amount" style="width: 14%;">Montant</th>
                            </tr>
                        </thead>
                        <tbody>
                            @foreach ($section['details']['expenses'] as $expense)
                                <tr class="{{ $loop->even ? 'alt' : '' }}">
                                    <td>{{ $expense['date'] }}</td>
                                    <td class="muted">{{ $expense['reference'] }}</td>
                                    <td>{{ $expense['category'] ?? '—' }}</td>
                                    <td>{{ $expense['designation'] ?? '—' }}</td>
                                    <td>{{ $payment($expense['payment_method']) }}</td>
                                    <td class="amount">{{ $money($expense['amount']) }}</td>
                                </tr>
                            @endforeach
                        </tbody>
                    </table>
                @else
                    <div class="empty">Aucune dépense détaillée sur la période.</div>
                @endif
            @endif
        </div>
    @empty
        <div class="empty" style="margin-top: 18px;">Aucune devise active n'est configurée pour générer le rapport.</div>
    @endforelse

    <div class="footer-note">
        Document généré automatiquement à partir des données persistées de Paroisse360.
        Les transactions annulées sont exclues des totaux et des répartitions.
        Les montants sont présentés séparément par devise, sans conversion.
    </div>
</body>
</html>