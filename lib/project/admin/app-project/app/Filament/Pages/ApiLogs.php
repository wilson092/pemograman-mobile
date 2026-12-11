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
                TextColumn::make('city')->label('Kota')->badge()->color('info')->placeholder('—')->searchable()->sortable(),
                TextColumn::make('endpoint')->label('Endpoint')->searchable()->wrap(),
                TextColumn::make('status_code')->label('Status')->badge()
                    ->color(fn ($state): string => (int) $state < 400 ? 'success' : 'danger'),
                TextColumn::make('latency_ms')->label('Latensi')->suffix(' ms')->sortable(),
            ])
            ->headerActions([
                Action::make('create')
                    ->label('Tambah API Log')
                    ->icon('heroicon-o-plus')
                    ->schema([
                        Grid::make(2)->schema([
                            TextInput::make('provider')->label('Provider')->default('openweather')->required()->maxLength(60),
                            TextInput::make('endpoint')->label('Endpoint')->placeholder('/weather')->required()->maxLength(255),
                            TextInput::make('status_code')->label('Status Code')->numeric()->minValue(100)->maxValue(599)->default(200)->required(),
                            TextInput::make('latency_ms')->label('Latensi (ms)')->numeric()->minValue(0)->default(100)->required(),
                        ]),
                    ])
                    ->action(function (array $data): void {
                        try {
                            $this->adminApiPost('/api/v1/admin/api-logs', [
                                'provider' => $data['provider'],
                                'endpoint' => $data['endpoint'],
                                'status_code' => (int) $data['status_code'],
                                'latency_ms' => (int) $data['latency_ms'],
                            ]);
                            $this->resetTable();
                            Notification::make()->title('API log berhasil ditambahkan')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal menambahkan API log'))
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
                            TextInput::make('provider')->label('Provider')->required()->maxLength(60),
                            TextInput::make('endpoint')->label('Endpoint')->required()->maxLength(255),
                            TextInput::make('status_code')->label('Status Code')->numeric()->minValue(100)->maxValue(599)->required(),
                            TextInput::make('latency_ms')->label('Latensi (ms)')->numeric()->minValue(0)->required(),
                        ]),
                    ])
                    ->fillForm(fn (array $record): array => $record)
                    ->action(function (array $data, array $record): void {
                        try {
                            $this->adminApiPut('/api/v1/admin/api-logs/' . $record['id'], [
                                'provider' => $data['provider'],
                                'endpoint' => $data['endpoint'],
                                'status_code' => (int) $data['status_code'],
                                'latency_ms' => (int) $data['latency_ms'],
                            ]);
                            $this->resetTable();
                            Notification::make()->title('API log berhasil diperbarui')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal memperbarui API log'))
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
                            $this->adminApiDelete('/api/v1/admin/api-logs/' . $record['id']);
                            $this->resetTable();
                            Notification::make()->title('API log berhasil dihapus')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal menghapus API log'))
                                ->danger()
                                ->send();
                        }
                    }),
            ])
            ->defaultSort('created_at', 'desc')
            ->emptyStateHeading('Belum ada API log');
    }
}
