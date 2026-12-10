<?php

namespace App\Filament\Pages;

use App\Filament\Support\FastApiAdmin;
use Filament\Actions\Action;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Notifications\Notification;
use Filament\Pages\Page;
use Filament\Schemas\Components\Grid;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Concerns\InteractsWithTable;
use Filament\Tables\Contracts\HasTable;
use Filament\Tables\Table;

class Roles extends Page implements HasTable
{
    use FastApiAdmin;
    use InteractsWithTable;

    protected static string | \BackedEnum | null $navigationIcon = 'heroicon-o-shield-check';
    protected static ?string $navigationLabel = 'Peran & Hak Akses';
    protected static string | \UnitEnum | null $navigationGroup = 'Manajemen';
    protected static ?int $navigationSort = 2;
    protected static ?string $title = 'Manajemen Peran';
    protected string $view = 'filament.pages.roles';

    public function table(Table $table): Table
    {
        return $table
            ->records(fn (): array => $this->adminApiGet('/api/v1/admin/roles'))
            ->columns([
                TextColumn::make('id')->label('ID')->sortable(),
                TextColumn::make('name')->label('Nama Peran')->badge()
                    ->color(fn (?string $state): string => $state === 'admin' ? 'warning' : 'info')
                    ->searchable()
                    ->sortable(),
                TextColumn::make('description')->label('Deskripsi')->wrap()->searchable(),
                TextColumn::make('permissions')->label('Hak Akses')->wrap()->placeholder('—'),
            ])
            ->headerActions([
                Action::make('create')
                    ->label('Tambah Peran')
                    ->icon('heroicon-o-plus')
                    ->schema([
                        Grid::make(1)->schema([
                            TextInput::make('name')->label('Nama peran')->required()->maxLength(40),
                            TextInput::make('description')->label('Deskripsi')->maxLength(255),
                            Textarea::make('permissions')
                                ->label('Hak akses (pisahkan dengan koma)')
                                ->placeholder('manage_users,manage_rules,view_logs')
                                ->maxLength(500),
                        ]),
                    ])
                    ->action(function (array $data): void {
                        try {
                            $this->adminApiPost('/api/v1/admin/roles', [
                                'name' => $data['name'],
                                'description' => $data['description'] ?? '',
                                'permissions' => $data['permissions'] ?? '',
                            ]);
                            $this->resetTable();
                            Notification::make()->title('Peran berhasil ditambahkan')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal menambahkan peran'))
                                ->danger()
                                ->send();
                        }
                    }),
            ])
            ->recordActions([
                Action::make('edit')
                    ->label('Ubah')
                    ->icon('heroicon-o-pencil-square')
                    ->schema([
                        Grid::make(1)->schema([
                            TextInput::make('name')->label('Nama peran')->required()->maxLength(40),
                            TextInput::make('description')->label('Deskripsi')->maxLength(255),
                            Textarea::make('permissions')->label('Hak akses')->maxLength(500),
                        ]),
                    ])
                    ->fillForm(fn (array $record): array => $record)
                    ->action(function (array $data, array $record): void {
                        try {
                            $this->adminApiPut('/api/v1/admin/roles/' . $record['id'], [
                                'name' => $data['name'],
                                'description' => $data['description'] ?? '',
                                'permissions' => $data['permissions'] ?? '',
                            ]);
                            $this->resetTable();
                            Notification::make()->title('Peran berhasil diperbarui')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal memperbarui peran'))
                                ->danger()
                                ->send();
                        }
                    }),
                Action::make('delete')
                    ->label('Hapus')
                    ->icon('heroicon-o-trash')
                    ->color('danger')
                    ->requiresConfirmation()
                    ->action(function (array $record): void {
                        try {
                            $this->adminApiDelete('/api/v1/admin/roles/' . $record['id']);
                            $this->resetTable();
                            Notification::make()->title('Peran berhasil dihapus')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal menghapus peran'))
                                ->danger()
                                ->send();
                        }
                    }),
            ])
            ->defaultSort('id')
            ->emptyStateHeading('Belum ada peran');
    }
}
