<?php

namespace App\Filament\Pages;

use App\Filament\Support\FastApiAdmin;
use Filament\Pages\Page;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Filament\Tables\Contracts\HasTable;
use Filament\Tables\Concerns\InteractsWithTable;

class ActivityLogs extends Page implements HasTable
{
    use FastApiAdmin;
    use InteractsWithTable;

    protected static string | \BackedEnum | null $navigationIcon = 'heroicon-o-clipboard-document-list';
    protected static ?string $navigationLabel = 'Activity Logs';
    protected static string | \UnitEnum | null $navigationGroup = 'Monitoring';
    protected static ?int $navigationSort = 2;
    protected static ?string $title = 'Activity Logs';
    protected string $view = 'filament.pages.activity-logs';

    public function table(Table $table): Table
    {
        return $table
            ->records(fn (): array => $this->adminApiGet('/api/v1/admin/activity-logs'))
            ->columns([
                TextColumn::make('created_at')->label('Waktu')->dateTime()->sortable(),
                TextColumn::make('action_code')->label('Kode aksi')->badge()->searchable(),
                TextColumn::make('message')->label('Pesan')->wrap()->searchable(),
                TextColumn::make('actor_email')->label('Aktor')->placeholder('—')->searchable(),
            ])
            ->defaultSort('created_at', 'desc')
            ->emptyStateHeading('Belum ada activity log');
    }
}