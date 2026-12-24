import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// تخزين محلي بسيط (يشتغل على الموبايل والويب):
/// نسخة تذاكر الفعالية للتحقق أوفلاين + طابور المسحات اللي مستنية مزامنة + سجل المسح.
class ScannerStore {
  static const _kToken = 'sc_token';
  static const _kEvent = 'sc_event';
  static const _kManifest = 'sc_manifest_';
  static const _kPending = 'sc_pending';
  static const _kLog = 'sc_log';
  static const _kDevice = 'sc_device';

  SharedPreferences? _p;

  Future<SharedPreferences> get _prefs async => _p ??= await SharedPreferences.getInstance();

  Future<String?> token() async => (await _prefs).getString(_kToken);
  Future<void> setToken(String? t) async {
    final p = await _prefs;
    if (t == null) {
      await p.remove(_kToken);
    } else {
      await p.setString(_kToken, t);
    }
  }

  Future<int> eventId() async => (await _prefs).getInt(_kEvent) ?? 0;
  Future<void> setEventId(int id) async => (await _prefs).setInt(_kEvent, id);

  Future<String> deviceId() async {
    final p = await _prefs;
    var d = p.getString(_kDevice);
    if (d == null || d.isEmpty) {
      d = 'app-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';
      await p.setString(_kDevice, d);
    }
    return d;
  }

  // ── نسخة التذاكر ─────────────────────────────────────────
  Future<void> saveManifest(int eventId, List<Map<String, dynamic>> rows) async {
    final p = await _prefs;
    await p.setString('$_kManifest$eventId', jsonEncode(rows));
  }

  Future<Map<String, Map<String, dynamic>>> manifest(int eventId) async {
    final p = await _prefs;
    final raw = p.getString('$_kManifest$eventId');
    if (raw == null || raw.isEmpty) return {};
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    return {for (final r in list) (r['code'] ?? '').toString().toUpperCase(): r};
  }

  Future<void> markUsed(int eventId, String code, DateTime at) async {
    final m = await manifest(eventId);
    final key = code.toUpperCase();
    final row = m[key];
    if (row != null) {
      row['status'] = 'used';
      row['used_at'] = at.toIso8601String();
      await saveManifest(eventId, m.values.toList());
    }
  }

  // ── طابور الأوفلاين ──────────────────────────────────────
  Future<List<Map<String, dynamic>>> pending() async {
    final p = await _prefs;
    final raw = p.getString(_kPending);
    if (raw == null || raw.isEmpty) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<int> pendingCount() async => (await pending()).length;

  Future<void> addPending(Map<String, dynamic> item) async {
    final p = await _prefs;
    final list = await pending()..add(item);
    await p.setString(_kPending, jsonEncode(list));
  }

  Future<void> clearPending() async {
    final p = await _prefs;
    await p.remove(_kPending);
  }

  // ── سجل المسح على الجهاز ─────────────────────────────────
  Future<List<Map<String, dynamic>>> log() async {
    final p = await _prefs;
    final raw = p.getString(_kLog);
    if (raw == null || raw.isEmpty) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> addLog(Map<String, dynamic> row) async {
    final p = await _prefs;
    final list = await log();
    list.insert(0, row);
    if (list.length > 300) list.removeRange(300, list.length);
    await p.setString(_kLog, jsonEncode(list));
  }

  Future<void> clearAll() async {
    final p = await _prefs;
    await p.remove(_kToken);
    await p.remove(_kEvent);
    await p.remove(_kLog);
    await p.remove(_kPending);
    final keys = p.getKeys().where((k) => k.startsWith(_kManifest)).toList();
    for (final k in keys) {
      await p.remove(k);
    }
  }
}
