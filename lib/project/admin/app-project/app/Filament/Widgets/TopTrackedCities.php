<?php

namespace App\Filament\Widgets;

use App\Filament\Support\FastApiAdmin;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Filament\Widgets\TableWidget;

class TopTrackedCities extends TableWidget
{
    use FastApiAdmin;

    protected static ?string $heading = 'Top Kota Paling Sering Dicari';
    protected static ?int $sort = 3;
    protected int | string | array $columnSpan = 'full';

    public function table(Table $table): Table
    {
        return $table
            ->records(function (): array {
                $cities = $this->adminApiGet('/api/v1/admin/tracked-cities');

                return array_slice($cities, 0, 5);
            })
            ->columns([
                TextColumn::make('city')->label('Kota')->weight('bold'),
                TextColumn::make('country_code')->label('Negara')->badge(),
                TextColumn::make('search_count')->label('Total Pencarian')->badge()->color('success'),
                TextColumn::make('last_searched_by')->label('Dicari Terakhir Oleh')->placeholder('Guest'),
                TextColumn::make('last_searched_at')->label('Terakhir Dicari')->dateTime(),
            ])
            ->paginated(false)
            ->emptyStateHeading('Belum ada kota terpantau');
    }
}
