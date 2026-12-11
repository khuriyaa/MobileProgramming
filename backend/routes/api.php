<?php

use App\Http\Controllers\Api\AdminCatalogController;
use App\Http\Controllers\Api\AdminController;
use App\Http\Controllers\Api\AdminUserController;
use App\Http\Controllers\Api\ApplicantController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CatalogController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::post('/auth/register', [AuthController::class, 'register'])->middleware('throttle:10,1');
    Route::post('/auth/login', [AuthController::class, 'login'])->middleware('throttle:10,1');

    Route::get('/admission-tracks', [CatalogController::class, 'tracks']);
    Route::get('/registration-periods', [CatalogController::class, 'periods']);
    Route::get('/registration-periods/current', [CatalogController::class, 'currentPeriod']);
    Route::get('/study-programs', [CatalogController::class, 'programs']);
    Route::get('/study-programs/{studyProgram}', [CatalogController::class, 'program']);

    Route::middleware('auth:sanctum')->group(function () {
        Route::get('/me', [AuthController::class, 'me']);
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::get('/registration-documents/{document}/download', [ApplicantController::class, 'downloadDocument']);
        Route::get('/notifications', [ApplicantController::class, 'notifications']);
        Route::patch('/notifications/{notification}/read', [ApplicantController::class, 'markNotificationRead']);

        Route::middleware('role:applicant')->group(function () {
            Route::get('/registrations', [ApplicantController::class, 'registrations']);
            Route::post('/registrations', [ApplicantController::class, 'storeRegistration']);
            Route::get('/registrations/{registration}', [ApplicantController::class, 'showRegistration']);
            Route::patch('/registrations/{registration}', [ApplicantController::class, 'updateRegistration']);
            Route::post('/registrations/{registration}/submit', [ApplicantController::class, 'submitRegistration']);
            Route::post('/registrations/{registration}/documents', [ApplicantController::class, 'uploadDocument']);
        });

        Route::middleware('role:admin')->prefix('admin')->group(function () {
            Route::get('/users', [AdminUserController::class, 'index']);
            Route::post('/users', [AdminUserController::class, 'store']);
            Route::patch('/users/{user}/role', [AdminUserController::class, 'updateRole']);

            Route::get('/registrations', [AdminController::class, 'registrations']);
            Route::patch('/registrations/{registration}', [AdminController::class, 'updateRegistration']);

            Route::post('/admission-tracks', [AdminCatalogController::class, 'storeTrack']);
            Route::patch('/admission-tracks/{track}', [AdminCatalogController::class, 'updateTrack']);
            Route::delete('/admission-tracks/{track}', [AdminCatalogController::class, 'deleteTrack']);

            Route::post('/study-programs', [AdminCatalogController::class, 'storeProgram']);
            Route::patch('/study-programs/{program}', [AdminCatalogController::class, 'updateProgram']);
            Route::delete('/study-programs/{program}', [AdminCatalogController::class, 'deleteProgram']);

            Route::post('/registration-periods', [AdminCatalogController::class, 'storePeriod']);
            Route::patch('/registration-periods/{period}', [AdminCatalogController::class, 'updatePeriod']);
            Route::delete('/registration-periods/{period}', [AdminCatalogController::class, 'deletePeriod']);
        });
    });
});
