<?php

namespace App\Filament\Pages;

use App\Filament\Support\FastApiAdmin;
use Filament\Pages\Dashboard;

class AdminDashboard extends Dashboard
{
    use FastApiAdmin;

    protected static ?string $title = 'Dashboard';

    protected static ?string $navigationLabel = 'Dashboard';

    public function getColumns(): int | array
    {
        return ['@xl' => 3, '!@lg' => 1];
    }

    public function getWidgets(): array
    {
        return [
            \App\Filament\Widgets\AdminOverview::class,
            \App\Filament\Widgets\RecentCitySearches::class,
            \App\Filament\Widgets\TopTrackedCities::class,
        ];
    }
}