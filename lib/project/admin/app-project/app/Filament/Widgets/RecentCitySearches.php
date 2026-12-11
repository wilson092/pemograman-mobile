<?php

namespace App\Filament\Widgets;

use App\Filament\Support\FastApiAdmin;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Filament\Widgets\TableWidget;

class RecentCitySearches extends TableWidget
{
    use FastApiAdmin;

    protected static ?string $heading = 'Aktivitas Pencarian Kota Terbaru';
    protected static ?int $sort = 2;
    protected int | string | array $columnSpan = 'full';

    public function table(Table $table): Table
    {
        return $table
            ->records(function (): array {
                $logs = $this->adminApiGet('/api/v1/admin/activity-logs');
                $searches = array_values(array_filter(
                    $logs,
                    fn (array $row): bool => ($row['action_code'] ?? '') === 'CITY_SEARCH'
                ));

                return array_slice($searches, 0, 8);
            })
            ->columns([
                TextColumn::make('created_at')->label('Waktu')->dateTime(),
                TextColumn::make('actor_email')->label('User / Aktor')->badge()->color('info')->placeholder('Guest'),
                TextColumn::make('message')->label('Kota yang Dicari')->wrap(),
            ])
            ->paginated(false)
            ->emptyStateHeading('Belum ada pencarian kota');
    }
}
