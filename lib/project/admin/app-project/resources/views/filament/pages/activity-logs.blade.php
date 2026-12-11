<x-filament-panels::page>
    <x-filament::section
        heading="Monitoring Activity Logs"
        description="Pantau catatan aktivitas pencarian kota, login pengguna, dan perubahan konfigurasi secara real-time."
        icon="heroicon-o-clipboard-document-list"
    >
        <div style="display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: 0.75rem; margin-bottom: 1rem;">
            <div>
                <label style="display: block; font-size: 0.75rem; margin-bottom: 0.25rem; opacity: 0.8;">Kode Aksi</label>
                <select wire:model.live="filterActionCode" class="fi-input" style="width: 100%; padding: 0.45rem 0.6rem; border-radius: 0.5rem; border: 1px solid rgba(255,255,255,0.15); background: rgba(255,255,255,0.04); color: inherit;">
                    <option value="">Semua Kode Aksi</option>
                    <option value="CITY_SEARCH">CITY_SEARCH</option>
                    <option value="USER_LOGIN">USER_LOGIN</option>
                    <option value="GOOGLE_LOGIN">GOOGLE_LOGIN</option>
                    <option value="GOOGLE_REGISTER">GOOGLE_REGISTER</option>
                    <option value="USER_REGISTERED">USER_REGISTERED</option>
                    <option value="WEATHER_RULE_UPDATED">WEATHER_RULE_UPDATED</option>
                </select>
            </div>
            <div>
                <label style="display: block; font-size: 0.75rem; margin-bottom: 0.25rem; opacity: 0.8;">Aktor (Email / Guest)</label>
                <input type="text" wire:model.live.debounce.300ms="filterActorEmail" placeholder="Cari email user atau Guest..." style="width: 100%; padding: 0.45rem 0.6rem; border-radius: 0.5rem; border: 1px solid rgba(255,255,255,0.15); background: rgba(255,255,255,0.04); color: inherit;" />
            </div>
            <div>
                <label style="display: block; font-size: 0.75rem; margin-bottom: 0.25rem; opacity: 0.8;">Dari Tanggal</label>
                <input type="date" wire:model.live="filterDateFrom" style="width: 100%; padding: 0.45rem 0.6rem; border-radius: 0.5rem; border: 1px solid rgba(255,255,255,0.15); background: rgba(255,255,255,0.04); color: inherit;" />
            </div>
            <div>
                <label style="display: block; font-size: 0.75rem; margin-bottom: 0.25rem; opacity: 0.8;">Sampai Tanggal</label>
                <input type="date" wire:model.live="filterDateUntil" style="width: 100%; padding: 0.45rem 0.6rem; border-radius: 0.5rem; border: 1px solid rgba(255,255,255,0.15); background: rgba(255,255,255,0.04); color: inherit;" />
            </div>
            <div style="display: flex; align-items: flex-end;">
                <x-filament::button color="gray" wire:click="resetFilters" size="sm">
                    Reset Filter
                </x-filament::button>
            </div>
        </div>

        {{ $this->table }}
    </x-filament::section>
</x-filament-panels::page>
