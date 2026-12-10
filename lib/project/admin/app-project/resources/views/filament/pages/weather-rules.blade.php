<x-filament-panels::page>
    <div style="display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 1rem; margin-bottom: 1.25rem;">
        <x-filament::section compact>
            <x-slot name="heading">Aturan Risiko</x-slot>
            <div style="font-size: 1.25rem; font-weight: 700; margin-bottom: 0.25rem;">3 Tingkat Kategori</div>
            <div style="font-size: 0.85rem; opacity: 0.75;">Rendah · Sedang · Tinggi</div>
        </x-filament::section>

        <x-filament::section compact>
            <x-slot name="heading">Sumber Data</x-slot>
            <div style="font-size: 1.25rem; font-weight: 700; margin-bottom: 0.25rem;">WeatherInsight API</div>
            <div style="font-size: 0.85rem; opacity: 0.75;">Tersimpan di PostgreSQL &amp; terhubung ke mobile</div>
        </x-filament::section>

        <x-filament::section compact>
            <x-slot name="heading">Sinkronisasi Mobile</x-slot>
            <div style="font-size: 1.25rem; font-weight: 700; margin-bottom: 0.25rem;">Otomatis</div>
            <div style="font-size: 0.85rem; opacity: 0.75;">Refresh saat dibuka &amp; setiap 30 detik</div>
        </x-filament::section>
    </div>

    <x-filament::section
        heading="Daftar Aturan Kategori Suhu"
        description="Perubahan batas suhu akan otomatis menyelaraskan aturan bersebelahan agar klasifikasi risiko di aplikasi mobile tetap konsisten."
        icon="heroicon-o-adjustments-horizontal"
    >
        {{ $this->table }}
    </x-filament::section>
</x-filament-panels::page>
