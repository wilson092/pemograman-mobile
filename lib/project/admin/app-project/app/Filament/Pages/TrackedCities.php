<?php

namespace App\Filament\Pages;

use App\Filament\Support\FastApiAdmin;
use Filament\Actions\Action;
use Filament\Forms\Components\TextInput;
use Filament\Notifications\Notification;
use Filament\Pages\Page;
use Filament\Schemas\Components\Grid;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Concerns\InteractsWithTable;
use Filament\Tables\Contracts\HasTable;
use Filament\Tables\Table;

class TrackedCities extends Page implements HasTable
{
    use FastApiAdmin;
    use InteractsWithTable;

    protected static string | \BackedEnum | null $navigationIcon = 'heroicon-o-map-pin';
    protected static ?string $navigationLabel = 'Kota Terpantau';
    protected static string | \UnitEnum | null $navigationGroup = 'Data Cuaca';
    protected static ?int $navigationSort = 2;
    protected static ?string $title = 'Daftar Kota Terpantau';
    protected string $view = 'filament.pages.tracked-cities';

    public function table(Table $table): Table
    {
        return $table
            ->records(fn (): array => $this->adminApiGet('/api/v1/admin/tracked-cities'))
            ->columns([
                TextColumn::make('city')->label('Kota')->searchable()->sortable(),
                TextColumn::make('country_code')->label('Negara')->badge()->sortable(),
                TextColumn::make('latitude')->label('Latitude')->numeric(decimalPlaces: 4),
                TextColumn::make('longitude')->label('Longitude')->numeric(decimalPlaces: 4),
                TextColumn::make('search_count')->label('Jumlah Pencarian')->badge()->color('success')->sortable(),
                TextColumn::make('last_searched_by')->label('Dicari Terakhir Oleh')->placeholder('Guest')->searchable()->sortable(),
                TextColumn::make('last_searched_at')->label('Terakhir Dicari')->dateTime()->sortable(),
            ])
            ->headerActions([
                Action::make('create')
                    ->label('Tambah Kota')
                    ->icon('heroicon-o-plus')
                    ->schema([
                        Grid::make(2)->schema([
                            TextInput::make('city')->label('Nama kota')->required()->maxLength(120),
                            TextInput::make('country_code')->label('Kode negara (2 huruf)')->default('ID')->required()->minLength(2)->maxLength(2),
                            TextInput::make('latitude')->label('Latitude')->numeric()->default(0)->required(),
                            TextInput::make('longitude')->label('Longitude')->numeric()->default(0)->required(),
                            TextInput::make('search_count')->label('Jumlah pencarian')->numeric()->minValue(1)->default(1)->required()->columnSpanFull(),
                        ]),
                    ])
                    ->action(function (array $data): void {
                        try {
                            $this->adminApiPost('/api/v1/admin/tracked-cities', [
                                'city' => $data['city'],
                                'country_code' => strtoupper($data['country_code']),
                                'latitude' => (float) $data['latitude'],
                                'longitude' => (float) $data['longitude'],
                                'search_count' => (int) $data['search_count'],
                            ]);
                            $this->resetTable();
                            Notification::make()->title('Kota terpantau berhasil ditambahkan')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal menambahkan kota terpantau'))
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
                            TextInput::make('city')->label('Nama kota')->required()->maxLength(120),
                            TextInput::make('country_code')->label('Kode negara (2 huruf)')->required()->minLength(2)->maxLength(2),
                            TextInput::make('latitude')->label('Latitude')->numeric()->required(),
                            TextInput::make('longitude')->label('Longitude')->numeric()->required(),
                            TextInput::make('search_count')->label('Jumlah pencarian')->numeric()->minValue(1)->required()->columnSpanFull(),
                        ]),
                    ])
                    ->fillForm(fn (array $record): array => $record)
                    ->action(function (array $data, array $record): void {
                        try {
                            $this->adminApiPut('/api/v1/admin/tracked-cities/' . $record['id'], [
                                'city' => $data['city'],
                                'country_code' => strtoupper($data['country_code']),
                                'latitude' => (float) $data['latitude'],
                                'longitude' => (float) $data['longitude'],
                                'search_count' => (int) $data['search_count'],
                            ]);
                            $this->resetTable();
                            Notification::make()->title('Kota terpantau berhasil diperbarui')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal memperbarui kota terpantau'))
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
                            $this->adminApiDelete('/api/v1/admin/tracked-cities/' . $record['id']);
                            $this->resetTable();
                            Notification::make()->title('Kota terpantau berhasil dihapus')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal menghapus kota terpantau'))
                                ->danger()
                                ->send();
                        }
                    }),
            ])
            ->defaultSort('search_count', 'desc')
            ->emptyStateHeading('Belum ada kota terpantau')
            ->emptyStateDescription('Kota yang dicari pengguna di aplikasi mobile akan otomatis tercatat di sini.');
    }
}
