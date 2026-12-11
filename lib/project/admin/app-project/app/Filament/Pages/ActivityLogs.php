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

    public string $filterActionCode = '';
    public string $filterActorEmail = '';
    public string $filterDateFrom = '';
    public string $filterDateUntil = '';

    public function resetFilters(): void
    {
        $this->filterActionCode = '';
        $this->filterActorEmail = '';
        $this->filterDateFrom = '';
        $this->filterDateUntil = '';
        $this->resetTable();
    }

    protected function getFilteredLogs(): array
    {
        $rows = $this->adminApiGet('/api/v1/admin/activity-logs');

        return array_values(array_filter($rows, function (array $row): bool {
            if ($this->filterActionCode !== '' && ($row['action_code'] ?? '') !== $this->filterActionCode) {
                return false;
            }
            if ($this->filterActorEmail !== '') {
                $actor = strtolower((string) ($row['actor_email'] ?? 'guest'));
                if (! str_contains($actor, strtolower(trim($this->filterActorEmail)))) {
                    return false;
                }
            }
            $createdAt = substr((string) ($row['created_at'] ?? ''), 0, 10);
            if ($this->filterDateFrom !== '' && $createdAt !== '' && $createdAt < $this->filterDateFrom) {
                return false;
            }
            if ($this->filterDateUntil !== '' && $createdAt !== '' && $createdAt > $this->filterDateUntil) {
                return false;
            }

            return true;
        }));
    }

    public function table(Table $table): Table
    {
        return $table
            ->records(fn (): array => $this->getFilteredLogs())
            ->columns([
                TextColumn::make('created_at')->label('Waktu')->dateTime()->sortable(),
                TextColumn::make('action_code')->label('Kode aksi')->badge()
                    ->color(fn (?string $state): string => match (strtoupper((string) $state)) {
                        'CITY_SEARCH' => 'success',
                        'USER_LOGIN', 'GOOGLE_LOGIN' => 'info',
                        'GOOGLE_REGISTER', 'USER_REGISTERED' => 'primary',
                        'WEATHER_RULE_UPDATED' => 'warning',
                        'USER_DELETED', 'WEATHER_RULE_DELETED', 'API_LOG_DELETED' => 'danger',
                        default => 'gray',
                    })
                    ->searchable(),
                TextColumn::make('message')->label('Pesan')->wrap()->searchable(),
                TextColumn::make('actor_email')->label('Aktor')->placeholder('Guest')->searchable(),
            ])
            ->headerActions([
                Action::make('create')
                    ->label('Tambah Activity Log')
                    ->icon('heroicon-o-plus')
                    ->schema([
                        Grid::make(2)->schema([
                            TextInput::make('action_code')->label('Kode aksi')->required()->maxLength(80),
                            TextInput::make('actor_email')->label('Email aktor (opsional)')->maxLength(255),
                            Textarea::make('message')->label('Pesan')->required()->maxLength(500)->columnSpanFull(),
                        ]),
                    ])
                    ->action(function (array $data): void {
                        try {
                            $this->adminApiPost('/api/v1/admin/activity-logs', [
                                'action_code' => $data['action_code'],
                                'message' => $data['message'],
                                'actor_email' => $data['actor_email'] ?? null,
                            ]);
                            $this->resetTable();
                            Notification::make()->title('Activity log berhasil ditambahkan')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal menambahkan activity log'))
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
                            TextInput::make('action_code')->label('Kode aksi')->required()->maxLength(80),
                            TextInput::make('actor_email')->label('Email aktor (opsional)')->maxLength(255),
                            Textarea::make('message')->label('Pesan')->required()->maxLength(500)->columnSpanFull(),
                        ]),
                    ])
                    ->fillForm(fn (array $record): array => $record)
                    ->action(function (array $data, array $record): void {
                        try {
                            $this->adminApiPut('/api/v1/admin/activity-logs/' . $record['id'], [
                                'action_code' => $data['action_code'],
                                'message' => $data['message'],
                                'actor_email' => $data['actor_email'] ?? null,
                            ]);
                            $this->resetTable();
                            Notification::make()->title('Activity log berhasil diperbarui')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal memperbarui activity log'))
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
                            $this->adminApiDelete('/api/v1/admin/activity-logs/' . $record['id']);
                            $this->resetTable();
                            Notification::make()->title('Activity log berhasil dihapus')->success()->send();
                        } catch (\Throwable $exception) {
                            Notification::make()
                                ->title($this->extractApiErrorMessage($exception, 'Gagal menghapus activity log'))
                                ->danger()
                                ->send();
                        }
                    }),
            ])
            ->defaultSort('created_at', 'desc')
            ->emptyStateHeading('Belum ada activity log');
    }
}
