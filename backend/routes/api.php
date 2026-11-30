<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\HealthController;
use App\Http\Middleware\EnsureUserIsActive;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| Routes API Paroisse360 — /api/v1
|--------------------------------------------------------------------------
|
| Le préfixe /api/v1 est défini dans bootstrap/app.php (apiPrefix).
|
*/

Route::middleware('throttle:60,1')->group(function (): void {
    Route::get('/health', HealthController::class)->name('api.v1.health');
});

Route::post('/auth/login', [AuthController::class, 'login'])
    ->middleware('throttle:5,1')
    ->name('api.v1.auth.login');

Route::middleware(['auth:sanctum', EnsureUserIsActive::class, 'throttle:60,1'])->group(function (): void {
    // Routes protégées par token Bearer (modules métier à venir).

    Route::post('/auth/logout', [AuthController::class, 'logout'])->name('api.v1.auth.logout');
    Route::get('/auth/me', [AuthController::class, 'me'])->name('api.v1.auth.me');
});
