<?php

namespace App\Filament\Pages;

use App\Filament\Support\FastApiAdmin;
use Filament\Pages\Page;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Filament\Tables\Contracts\HasTable;
use Filament\Tables\Concerns\InteractsWithTable;

class ApiLogs extends Page implements HasTable
{
    use FastApiAdmin;
    use InteractsWithTable;

    protected static string | \BackedEnum | null $navigationIcon = 'heroicon-o-signal';
    protected static ?string $navigationLabel = 'API Logs';
    protected static string | \UnitEnum | null $navigationGroup = 'Monitoring';
    protected static ?int $navigationSort = 1;
    protected static ?string $title = 'API Logs';
    protected string $view = 'filament.pages.api-logs';

    public function table(Table $table): Table
    {
        return $table
            ->records(fn (): array => $this->adminApiGet('/api/v1/admin/api-logs'))
            ->columns([
                TextColumn::make('created_at')->label('Waktu')->dateTime()->sortable(),
                TextColumn::make('provider')->label('Provider')->searchable(),
                TextColumn::make('endpoint')->label('Endpoint')->searchable()->wrap(),
                TextColumn::make('status_code')->label('Status')->badge()
                    ->color(fn ($state): string => $state < 400 ? 'success' : 'danger'),
                TextColumn::make('latency_ms')->label('Latensi')->suffix(' ms')->sortable(),
            ])
            ->defaultSort('created_at', 'desc')
            ->emptyStateHeading('Belum ada API log');
    }
}