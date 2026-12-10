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
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Concerns\InteractsWithTable;
use Filament\Tables\Contracts\HasTable;
use Filament\Tables\Table;

class WeatherRules extends Page implements HasTable
{
    use FastApiAdmin;
    use InteractsWithTable;

    protected static string | \BackedEnum | null $navigationIcon = 'heroicon-o-adjustments-horizontal';
    protected static ?string $navigationLabel = 'Aturan Cuaca';
    protected static string | \UnitEnum | null $navigationGroup = 'Data Cuaca';
    protected static ?int $navigationSort = 1;
    protected static ?string $title = 'Aturan Cuaca';
    protected string $view = 'filament.pages.weather-rules';

    public function table(Table $table): Table
    {
        return $table
            ->records(fn (): array => $this->adminApiGet('/api/v1/admin/weather-rules'))
            ->columns([
                TextColumn::make('name')->label('Nama aturan')->searchable()->sortable(),
                TextColumn::make('min_temperature')->label('Suhu minimum')->suffix(' °C')->sortable(),
                TextColumn::make('max_temperature')->label('Suhu maksimum')->suffix(' °C')->sortable(),
                TextColumn::make('level')->label('Level')->badge()
                    ->color(fn (?string $state): string => match (strtolower((string) $state)) {
                        'low' => 'info',
                        'moderate' => 'warning',
                        'high' => 'danger',
                        default => 'gray',
                    }),
            ])
            ->headerActions([
                Action::make('create')
                    ->label('Tambah Aturan')
                    ->icon('heroicon-o-plus')
                    ->schema([
                        Grid::make(2)->schema([
                            TextInput::make('name')->label('Nama aturan')->required()->maxLength(40),
                            Select::make('level')
                                ->label('Level risiko')
                                ->options([
                                    'low' => 'Rendah (low)',
                                    'moderate' => 'Sedang (moderate)',
                                    'high' => 'Tinggi (high)',
                                ])
                                ->required(),
                            TextInput::make('min_temperature')->label('Suhu minimum (°C)')->numeric()->required(),
                            TextInput::make('max_temperature')->label('Suhu maksimum (°C)')->numeric()->required(),
                        ]),
                    ])
                    ->action(function (array $data): void {
                        try {
                            $this->adminApiPost('/api/v1/admin/weather-rules', [
                                'name' => $data['name'],
                                'min_temperature' => (float) $data['min_temperature'],
                                'max_temperature' => (float) $data['max_temperature'],
                                'level' => $data['level'],
                            ]);
                            $this->resetTable();
                            Notification::make()->title('Aturan cuaca berhasil ditambahkan')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal menambahkan aturan cuaca'))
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
                            TextInput::make('name')->label('Nama aturan')->required()->maxLength(40),
                            Select::make('level')
                                ->label('Level risiko')
                                ->options([
                                    'low' => 'Rendah (low)',
                                    'moderate' => 'Sedang (moderate)',
                                    'high' => 'Tinggi (high)',
                                ])
                                ->required(),
                            TextInput::make('min_temperature')->label('Suhu minimum (°C)')->numeric()->required(),
                            TextInput::make('max_temperature')->label('Suhu maksimum (°C)')->numeric()->required(),
                            Toggle::make('sync_adjacent')
                                ->label('Sinkronkan batas aturan bersebelahan')
                                ->helperText('Otomatis menyesuaikan batas aturan bersebelahan agar aplikasi mobile tetap konsisten tanpa celah suhu.')
                                ->default(true)
                                ->columnSpanFull(),
                        ]),
                    ])
                    ->fillForm(fn (array $record): array => [
                        ...$record,
                        'sync_adjacent' => true,
                    ])
                    ->action(function (array $data, array $record): void {
                        try {
                            $this->adminApiPut('/api/v1/admin/weather-rules/' . $record['id'], [
                                'name' => $data['name'],
                                'min_temperature' => (float) $data['min_temperature'],
                                'max_temperature' => (float) $data['max_temperature'],
                                'level' => $data['level'],
                                'sync_adjacent' => (bool) ($data['sync_adjacent'] ?? true),
                            ]);
                            $this->resetTable();
                            Notification::make()->title('Aturan cuaca berhasil diperbarui')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal memperbarui aturan cuaca'))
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
                            $this->adminApiDelete('/api/v1/admin/weather-rules/' . $record['id']);
                            $this->resetTable();
                            Notification::make()->title('Aturan cuaca berhasil dihapus')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal menghapus aturan cuaca'))
                                ->danger()
                                ->send();
                        }
                    }),
            ])
            ->emptyStateHeading('Belum ada aturan cuaca')
            ->emptyStateDescription('Tambahkan data aturan cuaca ke database FastAPI.');
    }
}
