<#
.SYNOPSIS
    Verifie le socle Paroisse360 : backend Laravel + frontend Flutter.

.DESCRIPTION
    Execute les tests et controles statiques disponibles sans modifier les
    donnees de developpement (les tests backend utilisent SQLite en memoire).
#>

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

Write-Host '== Backend : tests ==' -ForegroundColor Cyan
Push-Location (Join-Path $root 'backend')
try {
    php artisan test
    if ($LASTEXITCODE -ne 0) { throw 'Les tests backend ont echoue.' }

    Write-Host '== Backend : style (Pint) ==' -ForegroundColor Cyan
    & vendor\bin\pint --test
    if ($LASTEXITCODE -ne 0) { throw 'Le controle de style backend a echoue.' }
}
finally {
    Pop-Location
}

Write-Host '== Frontend : analyse statique ==' -ForegroundColor Cyan
Push-Location (Join-Path $root 'frontend')
try {
    flutter analyze
    if ($LASTEXITCODE -ne 0) { throw "L'analyse Flutter a echoue." }

    Write-Host '== Frontend : tests ==' -ForegroundColor Cyan
    flutter test
    if ($LASTEXITCODE -ne 0) { throw 'Les tests Flutter ont echoue.' }
}
finally {
    Pop-Location
}

Write-Host 'Toutes les verifications sont passees.' -ForegroundColor Green
