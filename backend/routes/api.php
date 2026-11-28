<?php

use App\Http\Controllers\Api\V1\HealthController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| Routes API Paroisse360 — /api/v1
|--------------------------------------------------------------------------
|
| Le préfixe /api/v1 est défini dans bootstrap/app.php (apiPrefix).
| Les routes métier protégées seront ajoutées dans le groupe auth:sanctum
| au fur et à mesure de l'implémentation des modules.
|
*/

Route::middleware('throttle:60,1')->group(function (): void {
    Route::get('/health', HealthController::class)->name('api.v1.health');

    Route::middleware('auth:sanctum')->group(function (): void {
        // Routes protégées par token Bearer (modules métier à venir).
    });
});
