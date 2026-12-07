<?php

namespace App\Filament\Pages;

use App\Filament\Support\FastApiAdmin;
use Filament\Pages\Page;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Filament\Tables\Contracts\HasTable;
use Filament\Tables\Concerns\InteractsWithTable;
use Filament\Actions\Action;
use Filament\Forms\Components\TextInput;
use Filament\Schemas\Components\Grid;
use Filament\Notifications\Notification;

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
                TextColumn::make('name')->label('Nama aturan')->searchable(),
                TextColumn::make('min_temperature')->label('Suhu minimum')->suffix(' °C'),
                TextColumn::make('max_temperature')->label('Suhu maksimum')->suffix(' °C'),
                TextColumn::make('level')->label('Level')->badge(),
            ])
            ->recordActions([
                Action::make('edit')->label('Ubah')->schema([
                    Grid::make(2)->schema([
                        TextInput::make('min_temperature')->label('Suhu minimum (°C)')->numeric()->required(),
                        TextInput::make('max_temperature')->label('Suhu maksimum (°C)')->numeric()->required(),
                        TextInput::make('level')->label('Level')->required()->maxLength(20),
                    ]),
                ])->fillForm(fn (array $record): array => $record)
                    ->action(function (array $data, array $record): void {
                        try {
                            $this->adminApiPut('/api/v1/admin/weather-rules/'.$record['id'], [
                                'min_temperature' => (float) $data['min_temperature'],
                                'max_temperature' => (float) $data['max_temperature'],
                                'level' => $data['level'],
                            ]);
                            $this->resetTable();
                            Notification::make()->title('Aturan cuaca berhasil diperbarui')->success()->send();
                        } catch (\Throwable) {
                            Notification::make()->title('Gagal memperbarui aturan cuaca')->danger()->send();
                        }
                    }),
            ])
            ->emptyStateHeading('Belum ada aturan cuaca')
            ->emptyStateDescription('Tambahkan data aturan cuaca ke database FastAPI.');
    }
}