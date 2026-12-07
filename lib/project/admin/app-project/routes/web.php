<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\WeatherDashboardController;

Route::get('/', fn () => redirect('/admin'));
Route::get('/weather', WeatherDashboardController::class)
    ->middleware(['auth'])
    ->name('weather.dashboard');
