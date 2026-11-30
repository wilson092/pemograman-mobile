import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/health_service.dart';
import '../state/pengaturan.dart';

class StatusServerPage extends StatefulWidget {
  const StatusServerPage({super.key});

  @override
  State<StatusServerPage> createState() => _StatusServerPageState();
}

class _StatusServerPageState extends State<StatusServerPage> {
  Future<StatusServer>? _futureStatus;
  String? _lastApiUrl;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final apiUrlAktif = context.watch<PengaturanProvider>().savedApiUrl;
    if (_futureStatus == null || _lastApiUrl != apiUrlAktif) {
      _lastApiUrl = apiUrlAktif;
      _futureStatus = cekServer(baseUrl: apiUrlAktif);
    }
  }

  void _muatStatus() {
    final apiUrlAktif = context.read<PengaturanProvider>().savedApiUrl;
    setState(() {
      _lastApiUrl = apiUrlAktif;
      _futureStatus = cekServer(baseUrl: apiUrlAktif);
    });
  }

  @override
  Widget build(BuildContext context) {
    final apiUrlAktif = context.watch<PengaturanProvider>().savedApiUrl;

    return Scaffold(
      appBar: AppBar(title: const Text('Status Server API & DB')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Alamat API Aktif:', style: TextStyle(color: Colors.grey[600])),
                    const SizedBox(height: 4),
                    Text(
                      apiUrlAktif,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<StatusServer>(
                future: _futureStatus,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return _tampilanGalatJaringan(snapshot.error);
                  }
                  if (snapshot.hasData) {
                    return _tampilanStatusTerpisah(snapshot.data!);
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
            ElevatedButton.icon(
              onPressed: _muatStatus,
              icon: const Icon(Icons.refresh),
              label: const Text('Periksa Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tampilanGalatJaringan(Object? error) {
    return ListView(
      children: [
        _StatusTileCard(
          icon: Icons.cloud_off,
          iconColor: Colors.red,
          title: 'API FastAPI',
          statusLabel: 'Tidak Terhubung',
          statusColor: Colors.red,
          details: ['Galat jaringan / server tidak merespons:', '$error'],
        ),
        const SizedBox(height: 12),
        const _StatusTileCard(
          icon: Icons.storage,
          iconColor: Colors.grey,
          title: 'Database MySQL',
          statusLabel: 'Tidak Dapat Diperiksa',
          statusColor: Colors.grey,
          details: ['Database tidak bisa dicek karena API tidak terjangkau.'],
        ),
      ],
    );
  }

  Widget _tampilanStatusTerpisah(StatusServer data) {
    final dbSehat = data.databaseSehat;
    return ListView(
      children: [
        if (data.statusCode == 503)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'API hidup, database mati (HTTP 503)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        _StatusTileCard(
          icon: Icons.cloud_done,
          iconColor: Colors.green,
          title: 'API FastAPI',
          statusLabel: 'Hidup / Terhubung (HTTP ${data.statusCode})',
          statusColor: Colors.green,
          details: [
            'Status API: ${data.status}',
            'Waktu Server: ${data.waktuServer}',
            'Latensi: ${data.latensi.inMilliseconds} ms',
          ],
        ),
        const SizedBox(height: 12),
        _StatusTileCard(
          icon: dbSehat ? Icons.storage : Icons.error_outline,
          iconColor: dbSehat ? Colors.green : Colors.red,
          title: 'Database MySQL',
          statusLabel: dbSehat
              ? 'Terhubung (${data.database})'
              : 'Mati / Error (${data.database})',
          statusColor: dbSehat ? Colors.green : Colors.red,
          details: dbSehat
              ? ['Versi MySQL: ${data.mysqlVersion ?? "-"}']
              : ['Pesan galat: ${data.detail ?? "Koneksi database gagal"}'],
        ),
      ],
    );
  }
}

class _StatusTileCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String statusLabel;
  final Color statusColor;
  final List<String> details;

  const _StatusTileCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.statusLabel,
    required this.statusColor,
    required this.details,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 40, color: iconColor),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    statusLabel,
                    style: TextStyle(fontWeight: FontWeight.w600, color: statusColor),
                  ),
                  const SizedBox(height: 8),
                  for (final line in details)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(line),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
