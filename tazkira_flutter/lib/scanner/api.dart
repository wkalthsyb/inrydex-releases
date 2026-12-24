import 'dart:convert';
import 'package:http/http.dart' as http;

/// واجهة سيرفر المنصة — نفس عقود /api/v1/checkin/*
class ScannerApi {
  static const base = 'https://tazkaraegy.com/api/v1';
  String? token;

  ScannerApi({this.token});

  Map<String, String> get _h => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body, {Duration to = const Duration(seconds: 12)}) async {
    final r = await http.post(Uri.parse('$base$path'), headers: _h, body: jsonEncode(body)).timeout(to);
    return _decode(r);
  }

  Future<Map<String, dynamic>> _get(String path, {Duration to = const Duration(seconds: 12)}) async {
    final r = await http.get(Uri.parse('$base$path'), headers: _h).timeout(to);
    return _decode(r);
  }

  Map<String, dynamic> _decode(http.Response r) {
    final Map<String, dynamic> j;
    try {
      j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      return {'ok': false, 'error': 'رد غير مفهوم من السيرفر (${r.statusCode})'};
    }
    if (j['ok'] != true && j['error'] == null) j['error'] = 'خطأ ${r.statusCode}';
    return j;
  }

  Future<Map<String, dynamic>> login(String phone, String pass) =>
      _post('/login', {'phone': phone, 'pass': pass});

  Future<Map<String, dynamic>> events() => _get('/checkin/events');

  Future<Map<String, dynamic>> manifest(int eventId) => _get('/checkin/manifest?event_id=$eventId');

  Future<Map<String, dynamic>> check(String code, int eventId, String deviceId) => _post(
        '/checkin',
        {'code': code, 'event_id': eventId, 'device_id': deviceId},
        to: const Duration(seconds: 8),
      );

  Future<Map<String, dynamic>> sync(int eventId, List<Map<String, dynamic>> items) =>
      _post('/checkin/sync', {'event_id': eventId, 'items': items});

  Future<Map<String, dynamic>> live(int eventId) => _get('/checkin/live?event_id=$eventId');
}

class TicketInfo {
  final String code, holder, type, seat, status;
  TicketInfo({this.code = '', this.holder = '', this.type = '', this.seat = '', this.status = ''});

  factory TicketInfo.fromJson(Map<String, dynamic> j) => TicketInfo(
        code: (j['code'] ?? '').toString(),
        holder: (j['holder'] ?? '').toString(),
        type: (j['type'] ?? '').toString(),
        seat: (j['seat'] ?? '').toString(),
        status: (j['status'] ?? '').toString(),
      );
}

class ScanOutcome {
  final String status; // ok | used | invalid | foreign | wrong_event | offline | error
  final String message;
  final TicketInfo? ticket;
  final int total, entered, remaining;
  final DateTime at;

  ScanOutcome({
    required this.status,
    required this.message,
    this.ticket,
    this.total = 0,
    this.entered = 0,
    this.remaining = 0,
    DateTime? at,
  }) : at = at ?? DateTime.now();

  bool get isOk => status == 'ok';
  bool get isOffline => status == 'offline';

  factory ScanOutcome.fromJson(Map<String, dynamic> j, {DateTime? at}) {
    final c = (j['counts'] as Map?) ?? const {};
    return ScanOutcome(
      status: (j['status'] ?? (j['ok'] == true ? 'ok' : 'invalid')).toString(),
      message: (j['message'] ?? j['error'] ?? '').toString(),
      ticket: j['ticket'] is Map ? TicketInfo.fromJson(Map<String, dynamic>.from(j['ticket'] as Map)) : null,
      total: (c['total'] ?? 0) as int,
      entered: (c['entered'] ?? 0) as int,
      remaining: (c['remaining'] ?? 0) as int,
      at: at,
    );
  }
}
