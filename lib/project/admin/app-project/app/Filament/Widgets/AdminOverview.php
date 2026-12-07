<?php

namespace App\Filament\Widgets;

use App\Filament\Support\FastApiAdmin;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

class AdminOverview extends StatsOverviewWidget
{
    use FastApiAdmin;

    protected function getStats(): array
    {
        $users = $this->adminApiGet('/api/v1/admin/users');
        $rules = $this->adminApiGet('/api/v1/admin/weather-rules');
        $logs = $this->adminApiGet('/api/v1/admin/api-logs');

        return [
            Stat::make('Total pengguna', count($users))->description('Akun terdaftar'),
            Stat::make('Aturan cuaca', count($rules))->description('Aturan aktif pada API'),
            Stat::make('API logs', count($logs))->description('Catatan terbaru'),
        ];
    }
}