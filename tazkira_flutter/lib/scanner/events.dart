import 'package:flutter/material.dart';
import 'api.dart';
import 'store.dart';
import 'theme.dart';

class ScannerEvents extends StatefulWidget {
  final ScannerApi api;
  final ScannerStore store;
  final ValueChanged<Map<String, dynamic>> onPick;
  const ScannerEvents({super.key, required this.api, required this.store, required this.onPick});

  @override
  State<ScannerEvents> createState() => _ScannerEventsState();
}

class _ScannerEventsState extends State<ScannerEvents> {
  bool _busy = true;
  String? _err;
  List<Map<String, dynamic>> _events = [];
  String _staff = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _busy = true; _err = null; });
    try {
      final r = await widget.api.events();
      if (r['ok'] == true) {
        setState(() {
          _staff = (r['staff_name'] ?? '').toString();
          _events = ((r['events'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        });
      } else {
        setState(() => _err = (r['error'] ?? 'مش مسموح').toString());
      }
    } catch (_) {
      setState(() => _err = 'مفيش اتصال بالسيرفر — جرّب تاني');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick(Map<String, dynamic> e) async {
    final id = (e['id'] as num).toInt();
    await widget.store.setEventId(id);
    // نزّل نسخة التذاكر للتحقق أوفلاين (لو النت قطع في البوابة)
    try {
      final m = await widget.api.manifest(id);
      if (m['ok'] == true) {
        final rows = ((m['tickets'] as List?) ?? (m['rows'] as List?) ?? []).map((x) => Map<String, dynamic>.from(x as Map)).toList();
        await widget.store.saveManifest(id, rows);
      }
    } catch (_) {/* يشتغل باللي متخزن قبل كده */}
    widget.onPick(e);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('اختار الفعالية', style: aStyle(17, w: FontWeight.w700)),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator(color: kGold))
          : RefreshIndicator(
              color: kGold,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_staff.isNotEmpty) Text('أهلاً $_staff', style: aStyle(13, c: kDim)),
                  if (_err != null)
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: kBad.withValues(alpha: .12), borderRadius: BorderRadius.circular(14)),
                      child: Text(_err!, style: aStyle(13, c: kBad)),
                    ),
                  if (_events.isEmpty && _err == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Column(children: [
                        const Icon(Icons.event_busy_rounded, size: 46, color: kDim),
                        const SizedBox(height: 10),
                        Text('مفيش فعاليات متاحة لحسابك', style: aStyle(14, c: kDim)),
                      ]),
                    ),
                  for (final e in _events)
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      child: Material(
                      color: kCard,
                      shape: RoundedRectangleBorder(side: const BorderSide(color: kLine), borderRadius: BorderRadius.circular(16)),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        title: Text((e['title'] ?? '').toString(), style: aStyle(15, w: FontWeight.w700)),
                        subtitle: Text(_fmt((e['starts_at'] ?? '').toString()), style: aStyle(12.5, c: kDim)),
                        trailing: const Icon(Icons.chevron_left_rounded, color: kGold),
                        onTap: () => _pick(e),
                      ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  String _fmt(String iso) {
    try {
      final d = DateTime.parse(iso).toLocal();
      final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
      final ap = d.hour < 12 ? 'ص' : 'م';
      return '${d.day}/${d.month}/${d.year} — $h:${d.minute.toString().padLeft(2, '0')} $ap';
    } catch (_) {
      return iso;
    }
  }
}
