<x-filament-panels::page>
    <x-filament::section
        heading="Kota Terpantau (Tracked Cities)"
        description="Daftar kota yang pernah dicari pengguna di aplikasi mobile dan dapat menjadi dasar daftar kota favorit."
        icon="heroicon-o-map-pin"
    >
        {{ $this->table }}
    </x-filament::section>
</x-filament-panels::page>
