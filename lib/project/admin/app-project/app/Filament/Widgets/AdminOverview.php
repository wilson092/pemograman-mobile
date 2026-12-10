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
        $roles = $this->adminApiGet('/api/v1/admin/roles');
        $rules = $this->adminApiGet('/api/v1/admin/weather-rules');
        $cities = $this->adminApiGet('/api/v1/admin/tracked-cities');
        $apiLogs = $this->adminApiGet('/api/v1/admin/api-logs');
        $activityLogs = $this->adminApiGet('/api/v1/admin/activity-logs');
        $cacheStats = $this->adminApiGet('/api/v1/admin/cache-stats');

        $activeUsers = count(array_filter($users, fn (array $u): bool => (bool) ($u['is_active'] ?? false)));
        $activeCache = (int) ($cacheStats['active_entries'] ?? 0);
        $ttlMinutes = (int) ($cacheStats['ttl_minutes'] ?? 10);

        return [
            Stat::make('Total Pengguna', count($users))
                ->description("{$activeUsers} akun aktif")
                ->descriptionIcon('heroicon-m-users')
                ->color('info'),
            Stat::make('Manajemen Peran', count($roles))
                ->description('Peran & hak akses sistem')
                ->descriptionIcon('heroicon-m-shield-check')
                ->color('warning'),
            Stat::make('Aturan Cuaca', count($rules))
                ->description('Sinkron otomatis ke mobile')
                ->descriptionIcon('heroicon-m-adjustments-horizontal')
                ->color('success'),
            Stat::make('Kota Terpantau', count($cities))
                ->description('Riwayat pencarian pengguna')
                ->descriptionIcon('heroicon-m-map-pin')
                ->color('primary'),
            Stat::make('API & Aktivitas Log', count($apiLogs) . ' / ' . count($activityLogs))
                ->description('Log API & log aktivitas terbaru')
                ->descriptionIcon('heroicon-m-signal')
                ->color('info'),
            Stat::make("Cache Cuaca ({$ttlMinutes} Menit)", $activeCache)
                ->description('Entri cache OpenWeather aktif')
                ->descriptionIcon('heroicon-m-bolt')
                ->color('success'),
        ];
    }
}
