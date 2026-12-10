<x-filament-panels::page>
    <x-filament::section
        heading="Monitoring API Logs"
        description="Pantau riwayat panggilan ke OpenWeather API beserta status kode dan latensi."
        icon="heroicon-o-signal"
    >
        {{ $this->table }}
    </x-filament::section>
</x-filament-panels::page>
