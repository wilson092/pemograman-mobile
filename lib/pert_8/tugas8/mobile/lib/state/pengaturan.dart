import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class PengaturanProvider with ChangeNotifier {
  static const _keyDarkMode = 'isDarkMode';
  static const _keyWarnaTema = 'warnaTema';
  static const _keyTargetTabungan = 'targetTabungan';
  static const _keyApiUrl = 'apiUrl';

  bool _isDarkMode = false;
  String _warnaTema = 'Indigo';
  int _targetTabungan = 20000;
  String _apiUrl = apiUrl;

  bool get isDarkMode => _isDarkMode;
  String get warnaTema => _warnaTema;
  int get targetTabungan => _targetTabungan;
  String get savedApiUrl => _apiUrl;

  PengaturanProvider() {
    muatPengaturan();
  }

  Future<void> muatPengaturan() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool(_keyDarkMode) ?? false;
    _warnaTema = prefs.getString(_keyWarnaTema) ?? 'Indigo';
    _targetTabungan = prefs.getInt(_keyTargetTabungan) ?? 20000;
    final tersimpan = prefs.getString(_keyApiUrl);
    if (tersimpan != null && tersimpan.trim().isNotEmpty) {
      _apiUrl = normalisasiUrlApi(tersimpan);
    } else {
      _apiUrl = apiUrl;
    }
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _isDarkMode = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDarkMode, value);
  }

  Future<void> setWarnaTema(String value) async {
    _warnaTema = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyWarnaTema, value);
  }

  Future<void> setTargetTabungan(int value) async {
    _targetTabungan = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyTargetTabungan, value);
  }

  Future<void> setApiUrl(String value) async {
    final bersih = normalisasiUrlApi(value);
    _apiUrl = bersih;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyApiUrl, bersih);
  }

  Future<void> resetApiUrl() async {
    _apiUrl = apiUrl;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyApiUrl);
  }

  Color getSeedColor() {
    switch (_warnaTema) {
      case 'Blue':
        return Colors.blue;
      case 'Green':
        return Colors.green;
      case 'Teal':
        return Colors.teal;
      case 'Purple':
        return Colors.purple;
      case 'Orange':
        return Colors.orange;
      case 'Indigo':
      default:
        return Colors.indigo;
    }
  }
}
