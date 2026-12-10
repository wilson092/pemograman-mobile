<?php

namespace App\Filament\Pages;

use App\Filament\Support\FastApiAdmin;
use Filament\Actions\Action;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Notifications\Notification;
use Filament\Pages\Page;
use Filament\Schemas\Components\Grid;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Concerns\InteractsWithTable;
use Filament\Tables\Contracts\HasTable;
use Filament\Tables\Table;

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
                TextColumn::make('id')->label('ID')->sortable(),
                TextColumn::make('name')->label('Nama')->searchable()->sortable(),
                TextColumn::make('email')->label('Email')->searchable(),
                TextColumn::make('role')->label('Role')->badge()
                    ->color(fn (?string $state): string => $state === 'admin' ? 'warning' : 'info'),
                IconColumn::make('is_active')->label('Status')->boolean(),
            ])
            ->headerActions([
                Action::make('create')
                    ->label('Tambah Pengguna')
                    ->icon('heroicon-o-user-plus')
                    ->schema([
                        Grid::make(2)->schema([
                            TextInput::make('name')->label('Nama')->required()->maxLength(120),
                            TextInput::make('email')->label('Email')->email()->required()->maxLength(255),
                            TextInput::make('password')->label('Password')->password()->required()->minLength(6)->maxLength(128),
                            Select::make('role')
                                ->label('Role')
                                ->options([
                                    'user' => 'User',
                                    'admin' => 'Admin',
                                ])
                                ->default('user')
                                ->required(),
                            Toggle::make('is_active')
                                ->label('Akun aktif')
                                ->default(true)
                                ->columnSpanFull(),
                        ]),
                    ])
                    ->action(function (array $data): void {
                        try {
                            $this->adminApiPost('/api/v1/admin/users', [
                                'name' => $data['name'],
                                'email' => $data['email'],
                                'password' => $data['password'],
                                'role' => $data['role'],
                                'is_active' => (bool) ($data['is_active'] ?? true),
                            ]);
                            $this->resetTable();
                            Notification::make()->title('Pengguna berhasil ditambahkan')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal menambahkan pengguna'))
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
                        Grid::make(2)->schema([
                            TextInput::make('name')->label('Nama')->required()->maxLength(120),
                            TextInput::make('email')->label('Email')->email()->required()->maxLength(255),
                            Select::make('role')
                                ->label('Role')
                                ->options([
                                    'user' => 'User',
                                    'admin' => 'Admin',
                                ])
                                ->required(),
                            TextInput::make('password')
                                ->label('Password baru (opsional)')
                                ->password()
                                ->minLength(6)
                                ->maxLength(128)
                                ->helperText('Kosongkan jika tidak ingin mengubah password.'),
                            Toggle::make('is_active')
                                ->label('Akun aktif')
                                ->columnSpanFull(),
                        ]),
                    ])
                    ->fillForm(fn (array $record): array => [
                        'name' => $record['name'] ?? '',
                        'email' => $record['email'] ?? '',
                        'role' => $record['role'] ?? 'user',
                        'is_active' => (bool) ($record['is_active'] ?? true),
                        'password' => '',
                    ])
                    ->action(function (array $data, array $record): void {
                        try {
                            $payload = [
                                'name' => $data['name'],
                                'email' => $data['email'],
                                'role' => $data['role'],
                                'is_active' => (bool) ($data['is_active'] ?? true),
                            ];
                            if (! empty($data['password'])) {
                                $payload['password'] = $data['password'];
                            }

                            $this->adminApiPut('/api/v1/admin/users/' . $record['id'], $payload);
                            $this->resetTable();
                            Notification::make()->title('Pengguna berhasil diperbarui')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal memperbarui pengguna'))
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
                            $this->adminApiDelete('/api/v1/admin/users/' . $record['id']);
                            $this->resetTable();
                            Notification::make()->title('Pengguna berhasil dihapus')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal menghapus pengguna'))
                                ->danger()
                                ->send();
                        }
                    }),
            ])
            ->defaultSort('id')
            ->emptyStateHeading('Belum ada pengguna');
    }
}
