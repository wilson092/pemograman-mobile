<?php

namespace App\Http\Controllers;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;
use Illuminate\View\View;

class WeatherDashboardController
{
    public function __invoke(): View
    {
        $baseUrl = rtrim((string) config('services.fastapi.base_url'), '/');
        $health = null;
        $weather = null;
        $error = null;

        try {
            $health = Http::timeout(5)->get($baseUrl . '/health')->throw()->json();
            $weather = Http::timeout(12)
                ->get($baseUrl . '/api/v1/weather/current', ['city' => request('city', 'Jakarta')])
                ->throw()
                ->json();
        } catch (ConnectionException) {
            $error = 'Tidak dapat terhubung ke WeatherInsight API.';
        } catch (\Throwable $exception) {
            $error = data_get($exception, 'response.body') ?: $exception->getMessage();
        }

        return view('weather-dashboard', compact('health', 'weather', 'error'));
    }
}