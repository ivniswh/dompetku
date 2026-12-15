import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/format.dart';

class AppState extends ChangeNotifier {
  late SharedPreferences _prefs;

  ThemeMode themeMode = ThemeMode.system;
  String userName = 'Ivan';
  String webAppUrl = '';
  String apiToken = '';
  String month = currentMonthKey();
  DashboardData data = DashboardData.empty(currentMonthKey());
  bool loading = false;
  String? error;
  DateTime? lastSync;
  List<String> contacts = ['Andi', 'Budi', 'Siti', 'Rian'];
  List<Map<String, dynamic>> _pending = [];

  int get pendingCount => _pending.length;
  bool get isDemo => webAppUrl.trim().isEmpty;
  ApiService get _api => ApiService(webAppUrl.trim(), apiToken.trim());

  List<String> get allContacts {
    final out = <String>[...contacts];
    for (final k in data.kontak) {
      if (!out.contains(k)) out.add(k);
    }
    return out;
  }

  // ---------------- Init & persistensi ----------------
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final t = _prefs.getString('theme_mode');
    themeMode = t == 'dark'
        ? ThemeMode.dark
        : t == 'light'
            ? ThemeMode.light
            : ThemeMode.system;
    userName = _prefs.getString('user_name') ?? 'Ivan';
    webAppUrl = _prefs.getString('web_app_url') ?? '';
    apiToken = _prefs.getString('api_token') ?? '';
    contacts = _prefs.getStringList('contacts') ?? contacts;
    final p = _prefs.getString('pending');
    if (p != null) {
      try {
        _pending = (jsonDecode(p) as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } catch (_) {}
    }
    _loadCache(month);
    unawaited(refresh());
  }

  void _loadCache(String m) {
    if (isDemo) {
      data = DashboardData.demo(m);
      return;
    }
    final c = _prefs.getString('cache_$m');
    if (c != null) {
      try {
        data = DashboardData.fromJson(jsonDecode(c) as Map<String, dynamic>);
        return;
      } catch (_) {}
    }
    data = DashboardData.empty(m);
  }

  void _saveCache() {
    if (isDemo) return;
    _prefs.setString('cache_${data.month}', jsonEncode(data.toJson()));
  }

  void _savePending() => _prefs.setString('pending', jsonEncode(_pending));

  String _msg(Object e) {
    if (e is ApiException) return e.message;
    if (e is TimeoutException) return 'Koneksi timeout.';
    return 'Tidak dapat terhubung ke server.';
  }

  // ---------------- Pengaturan ----------------
  Future<void> setDark(bool dark) async {
    themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    await _prefs.setString('theme_mode', dark ? 'dark' : 'light');
    notifyListeners();
  }

  Future<void> setUserName(String n) async {
    userName = n.trim().isEmpty ? 'Ivan' : n.trim();
    await _prefs.setString('user_name', userName);
    notifyListeners();
  }

  Future<void> saveConnection(String url, String token) async {
    webAppUrl = url.trim();
    apiToken = token.trim();
    await _prefs.setString('web_app_url', webAppUrl);
    await _prefs.setString('api_token', apiToken);
    _loadCache(month);
    notifyListeners();
    await refresh();
  }

  Future<String> testConnection(String url, String token) async {
    if (url.trim().isEmpty) return 'URL masih kosong.';
    try {
      await ApiService(url.trim(), token.trim()).ping();
      return 'Berhasil terhubung ke Google Sheets ✔';
    } catch (e) {
      return 'Gagal: ${_msg(e)}';
    }
  }

  Future<void> clearCache() async {
    for (final k in _prefs.getKeys().where((k) => k.startsWith('cache_')).toList()) {
      await _prefs.remove(k);
    }
    _pending = [];
    _savePending();
    _loadCache(month);
    notifyListeners();
  }

  Future<void> setMonth(String m) async {
    month = m;
    _loadCache(m);
    notifyListeners();
    await refresh();
  }

  // ---------------- Sinkronisasi ----------------
  Future<void> _flushPending() async {
    if (_pending.isEmpty) return;
    for (final p in List<Map<String, dynamic>>.from(_pending)) {
      try {
        await _api.post({'action': 'addTransaksi', ...p});
        _pending.remove(p);
      } catch (e) {
        if (e is ApiException && !e.message.startsWith('Server membalas')) {
          // Error validasi dari server: buang agar tidak menyumbat antrean.
          if (!e.message.contains('Balasan bukan JSON')) _pending.remove(p);
        }
        break;
      }
    }
    _savePending();
  }

  Future<void> refresh() async {
    if (isDemo) {
      data = DashboardData.demo(month);
      error = null;
      notifyListeners();
      return;
    }
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _flushPending();
      final json = await _api.getDashboard(month);
      final d = DashboardData.fromJson(json);
      for (final p in _pending) {
        d.applyTx(TxItem.fromJson(p));
      }
      data = d;
      _saveCache();
      lastSync = DateTime.now();
      for (final k in d.kontak) {
        if (!contacts.contains(k)) contacts.add(k);
      }
      _prefs.setStringList('contacts', contacts);
    } catch (e) {
      error = '${_msg(e)} Menampilkan data tersimpan.';
    }
    loading = false;
    notifyListeners();
  }

  // ---------------- Aksi ----------------
  Future<String> addTransaction(TxItem t) async {
    data.applyTx(t);
    if (t.namaTeman.isNotEmpty && !contacts.contains(t.namaTeman)) {
      contacts.add(t.namaTeman);
      _prefs.setStringList('contacts', contacts);
    }
    _saveCache();
    notifyListeners();
    if (isDemo) return 'Tersimpan (mode demo — belum terhubung ke Google Sheets)';
    try {
      await _api.post({'action': 'addTransaksi', ...t.toJson()});
      await refresh();
      return 'Transaksi tersimpan ke Google Sheets ✔';
    } catch (e) {
      _pending.add(t.toJson());
      _savePending();
      notifyListeners();
      return 'Belum terkirim (${_msg(e)}). Disimpan lokal & dikirim ulang otomatis.';
    }
  }

  Future<String> markLunas(DebtItem debt) async {
    data.debts.removeWhere((x) => x.id == debt.id);
    _saveCache();
    notifyListeners();
    if (isDemo) return 'Ditandai lunas (mode demo)';
    try {
      await _api.post({'action': 'lunas', 'id': debt.id});
      await refresh();
      return 'Ditandai lunas ✔';
    } catch (e) {
      await refresh();
      return 'Gagal memperbarui status: ${_msg(e)}';
    }
  }

  Future<String> setBudget(double total) async {
    if (isDemo) {
      data.budget.total = total;
      notifyListeners();
      return 'Budget diubah (mode demo)';
    }
    try {
      await _api.post({'action': 'setBudget', 'month': month, 'total': total});
      await refresh();
      return 'Budget ${monthLabel(month)} diperbarui ✔';
    } catch (e) {
      return 'Gagal: ${_msg(e)}';
    }
  }
}
