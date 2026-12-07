<!doctype html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>WeatherInsight · Cuaca</title>
    <style>
        body{font:16px system-ui,sans-serif;background:#f3f6fa;color:#182230;margin:0;padding:40px}
        main{max-width:760px;margin:auto}.card{background:white;border-radius:16px;padding:24px;margin:16px 0;box-shadow:0 4px 20px #10203012}
        h1{margin-top:0}form{display:flex;gap:10px}input,button{font:inherit;padding:11px 14px;border:1px solid #ccd5df;border-radius:8px}input{flex:1}button{background:#1677d2;color:white;border:0;cursor:pointer}
        .temp{font-size:52px;font-weight:700}.muted{color:#64748b}.error{color:#b42318;background:#fff1f0;padding:14px;border-radius:8px}
    </style>
</head>
<body><main>
    <h1>WeatherInsight</h1>
    <p class="muted">Dashboard admin · data cuaca diproses melalui FastAPI.</p>
    <section class="card">
        <form method="get" action="{{ route('weather.dashboard') }}">
            <input name="city" value="{{ request('city', 'Jakarta') }}" aria-label="Nama kota" required>
            <button type="submit">Cari kota</button>
        </form>
    </section>
    @if ($error)<p class="error">{{ $error }}</p>@endif
    @if ($health)<section class="card"><strong>API:</strong> {{ $health['status'] ?? 'unknown' }}</section>@endif
    @if ($weather)
        <section class="card">
            <h2>{{ $weather['city'] }}, {{ $weather['country_code'] }}</h2>
            <div class="temp">{{ round($weather['temperature']) }}°C</div>
            <p>{{ $weather['condition'] }}</p>
            <p>Kelembapan {{ $weather['humidity'] }}% · Angin {{ $weather['wind_speed'] }} m/s · Tekanan {{ $weather['pressure'] }} hPa</p>
            <p class="muted">{{ $weather['latitude'] }}, {{ $weather['longitude'] }}</p>
        </section>
    @endif
    <p><a href="/admin">Panel Filament</a></p>
</main></body></html>