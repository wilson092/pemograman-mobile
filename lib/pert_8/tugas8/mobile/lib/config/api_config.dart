/// Alamat bawaan server API. `10.0.2.2` adalah alamat khusus emulator Android
/// menuju `localhost` milik komputer host.
const apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

/// Batas waktu tunggu setiap permintaan ke server.
const batasWaktu = Duration(seconds: 10);

/// Menghapus spasi tepi dan tanda `/` berlebih di akhir URL.
String normalisasiUrlApi(String url) {
  return url.trim().replaceAll(RegExp(r'/+$'), '');
}

/// Memvalidasi format URL API (wajib http/https dan memiliki host).
String? validasiUrlApi(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Alamat API wajib diisi';
  }
  final bersih = normalisasiUrlApi(value);
  final uri = Uri.tryParse(bersih);
  if (uri == null || !uri.hasScheme || (uri.scheme != 'http' && uri.scheme != 'https')) {
    return 'URL harus diawali http:// atau https://';
  }
  if (uri.host.isEmpty) {
    return 'Host URL tidak valid (contoh: http://10.0.2.2:8000)';
  }
  return null;
}
