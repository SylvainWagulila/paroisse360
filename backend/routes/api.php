<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\ContributionController;
use App\Http\Controllers\Api\V1\DashboardController;
use App\Http\Controllers\Api\V1\EventController;
use App\Http\Controllers\Api\V1\ExpenseController;
use App\Http\Controllers\Api\V1\FinancialReportController;
use App\Http\Controllers\Api\V1\HealthController;
use App\Http\Controllers\Api\V1\MemberCardController;
use App\Http\Controllers\Api\V1\MemberController;
use App\Http\Controllers\Api\V1\MemberPhotoController;
use App\Http\Controllers\Api\V1\PublicMemberVerificationController;
use App\Http\Controllers\Api\V1\UserController;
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

// Vérification publique d'une carte : aucune authentification, signature obligatoire.
Route::get('/public/member-verifications/{member}', [PublicMemberVerificationController::class, 'show'])
    ->whereNumber('member')
    ->middleware('throttle:30,1')
    ->name('api.v1.public.member-verifications.show');

Route::middleware(['auth:sanctum', EnsureUserIsActive::class, 'throttle:60,1'])->group(function (): void {
    // Routes protégées par token Bearer (modules métier à venir).

    Route::post('/auth/logout', [AuthController::class, 'logout'])->name('api.v1.auth.logout');
    Route::get('/auth/me', [AuthController::class, 'me'])->name('api.v1.auth.me');

    Route::get('/users', [UserController::class, 'index'])
        ->middleware('permission:users.view')
        ->name('api.v1.users.index');

    Route::post('/users', [UserController::class, 'store'])
        ->middleware('permission:users.create')
        ->name('api.v1.users.store');

    Route::get('/users/roles', [UserController::class, 'roles'])
        ->middleware('permission:users.manage_roles')
        ->name('api.v1.users.roles');

    Route::get('/users/{user}', [UserController::class, 'show'])
        ->whereNumber('user')
        ->middleware('permission:users.view')
        ->name('api.v1.users.show');

    Route::put('/users/{user}', [UserController::class, 'update'])
        ->whereNumber('user')
        ->middleware('permission:users.update')
        ->name('api.v1.users.update');

    Route::put('/users/{user}/roles', [UserController::class, 'updateRoles'])
        ->whereNumber('user')
        ->middleware('permission:users.manage_roles')
        ->name('api.v1.users.roles.update');

    Route::patch('/users/{user}/status', [UserController::class, 'updateStatus'])
        ->whereNumber('user')
        ->middleware('permission:users.deactivate')
        ->name('api.v1.users.status.update');

    Route::get('/dashboard/summary', [DashboardController::class, 'summary'])
        ->middleware('permission:dashboard.view')
        ->name('api.v1.dashboard.summary');

    Route::get('/dashboard/charts', [DashboardController::class, 'charts'])
        ->middleware('permission:dashboard.view')
        ->name('api.v1.dashboard.charts');

    Route::get('/dashboard/recent-activities', [DashboardController::class, 'recentActivities'])
        ->middleware('permission:dashboard.view')
        ->name('api.v1.dashboard.recent-activities');

    Route::get('/dashboard/upcoming-events', [DashboardController::class, 'upcomingEvents'])
        ->middleware('permission:dashboard.view')
        ->name('api.v1.dashboard.upcoming-events');

    Route::get('/members', [MemberController::class, 'index'])
        ->middleware('permission:members.view')
        ->name('api.v1.members.index');

    Route::post('/members', [MemberController::class, 'store'])
        ->middleware('permission:members.create')
        ->name('api.v1.members.store');

    Route::get('/members/{member}', [MemberController::class, 'show'])
        ->whereNumber('member')
        ->middleware('permission:members.view')
        ->name('api.v1.members.show');

    Route::put('/members/{member}', [MemberController::class, 'update'])
        ->whereNumber('member')
        ->middleware('permission:members.update')
        ->name('api.v1.members.update');

    Route::post('/members/{member}/archive', [MemberController::class, 'archive'])
        ->whereNumber('member')
        ->middleware('permission:members.archive')
        ->name('api.v1.members.archive');

    Route::post('/members/{member}/restore', [MemberController::class, 'restore'])
        ->whereNumber('member')
        ->middleware('permission:members.restore')
        ->name('api.v1.members.restore');

    Route::get('/members/{member}/photo', [MemberPhotoController::class, 'show'])
        ->whereNumber('member')
        ->middleware('permission:members.view')
        ->name('api.v1.members.photo.show');

    Route::post('/members/{member}/photo', [MemberPhotoController::class, 'store'])
        ->whereNumber('member')
        ->middleware('permission:members.update')
        ->name('api.v1.members.photo.store');

    Route::delete('/members/{member}/photo', [MemberPhotoController::class, 'destroy'])
        ->whereNumber('member')
        ->middleware('permission:members.update')
        ->name('api.v1.members.photo.destroy');

    Route::get('/members/{member}/card/pdf', [MemberCardController::class, 'download'])
        ->whereNumber('member')
        ->middleware('permission:members.view')
        ->name('api.v1.members.card.pdf');

    Route::get('/events', [EventController::class, 'index'])
        ->middleware('permission:events.view')
        ->name('api.v1.events.index');

    Route::post('/events', [EventController::class, 'store'])
        ->middleware('permission:events.create')
        ->name('api.v1.events.store');

    Route::get('/events/{event}', [EventController::class, 'show'])
        ->whereNumber('event')
        ->middleware('permission:events.view')
        ->name('api.v1.events.show');

    Route::put('/events/{event}', [EventController::class, 'update'])
        ->whereNumber('event')
        ->middleware('permission:events.update')
        ->name('api.v1.events.update');

    Route::post('/events/{event}/cancel', [EventController::class, 'cancel'])
        ->whereNumber('event')
        ->middleware('permission:events.cancel')
        ->name('api.v1.events.cancel');

    Route::get('/contributions', [ContributionController::class, 'index'])
        ->middleware('permission:contributions.view')
        ->name('api.v1.contributions.index');

    Route::post('/contributions', [ContributionController::class, 'store'])
        ->middleware('permission:contributions.create')
        ->name('api.v1.contributions.store');

    Route::get('/contributions/{contribution}', [ContributionController::class, 'show'])
        ->whereNumber('contribution')
        ->middleware('permission:contributions.view')
        ->name('api.v1.contributions.show');

    Route::put('/contributions/{contribution}', [ContributionController::class, 'update'])
        ->whereNumber('contribution')
        ->middleware('permission:contributions.update')
        ->name('api.v1.contributions.update');

    Route::post('/contributions/{contribution}/cancel', [ContributionController::class, 'cancel'])
        ->whereNumber('contribution')
        ->middleware('permission:contributions.cancel')
        ->name('api.v1.contributions.cancel');

    Route::get('/expenses', [ExpenseController::class, 'index'])
        ->middleware('permission:expenses.view')
        ->name('api.v1.expenses.index');

    Route::post('/expenses', [ExpenseController::class, 'store'])
        ->middleware('permission:expenses.create')
        ->name('api.v1.expenses.store');

    Route::get('/expenses/{expense}', [ExpenseController::class, 'show'])
        ->whereNumber('expense')
        ->middleware('permission:expenses.view')
        ->name('api.v1.expenses.show');

    Route::put('/expenses/{expense}', [ExpenseController::class, 'update'])
        ->whereNumber('expense')
        ->middleware('permission:expenses.update')
        ->name('api.v1.expenses.update');

    Route::post('/expenses/{expense}/cancel', [ExpenseController::class, 'cancel'])
        ->whereNumber('expense')
        ->middleware('permission:expenses.cancel')
        ->name('api.v1.expenses.cancel');

    Route::get('/reports/financial/pdf', [FinancialReportController::class, 'download'])
        ->middleware('permission:reports.financial.export')
        ->name('api.v1.reports.financial.pdf');
});
