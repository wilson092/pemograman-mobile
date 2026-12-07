<?php

namespace App\Filament\Pages;

use App\Filament\Support\FastApiAdmin;
use Filament\Pages\Page;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Filament\Tables\Contracts\HasTable;
use Filament\Tables\Concerns\InteractsWithTable;

class Users extends Page implements HasTable
{
    use FastApiAdmin;
    use InteractsWithTable;

    protected static string | \BackedEnum | null $navigationIcon = 'heroicon-o-users';
    protected static ?string $navigationLabel = 'Pengguna';
    protected static string | \UnitEnum | null $navigationGroup = 'Manajemen';
    protected static ?int $navigationSort = 1;
    protected static ?string $title = 'Pengguna';
    protected string $view = 'filament.pages.users';

    public function table(Table $table): Table
    {
        return $table
            ->records(fn (): array => $this->adminApiGet('/api/v1/admin/users'))
            ->columns([
                TextColumn::make('name')->label('Nama')->searchable()->sortable(),
                TextColumn::make('email')->label('Email')->searchable(),
                TextColumn::make('role')->label('Role')->badge(),
                IconColumn::make('is_active')->label('Status')->boolean(),
            ])
            ->defaultSort('id')
            ->emptyStateHeading('Belum ada pengguna');
    }
}