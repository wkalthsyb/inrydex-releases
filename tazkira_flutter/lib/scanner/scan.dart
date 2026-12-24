import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'api.dart';
import 'live.dart';
import 'store.dart';
import 'theme.dart';

class ScanScreen extends StatefulWidget {
  final ScannerApi api;
  final ScannerStore store;
  final Map<String, dynamic> event;
  final bool enableCamera;
  const ScanScreen({super.key, required this.api, required this.store, required this.event, this.enableCamera = true});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _manual = TextEditingController();
  MobileScannerController? _cam;
  Timer? _clear;
  String? _lastCode;
  DateTime _lastAt = DateTime.fromMillisecondsSinceEpoch(0);
  ScanOutcome? _out;
  bool _busy = false;
  int _total = 0, _entered = 0, _pending = 0;
  int get _eid => (widget.event['id'] as num).toInt();

  @override
  void initState() {
    super.initState();
    if (widget.enableCamera && !kIsWeb) {
      _cam = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates, facing: CameraFacing.back);
    }
    _refresh();
  }

  @override
  void dispose() {
    _clear?.cancel();
    _cam?.dispose();
    _manual.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final p = await widget.store.pendingCount();
    if (mounted) setState(() => _pending = p);
    try {
      final r = await widget.api.live(_eid);
      if (r['ok'] == true && mounted) {
        setState(() {
          _total = (r['total'] ?? 0) as int;
          _entered = (r['entered'] ?? 0) as int;
        });
      }
    } catch (_) {/* أوفلاين — الأرقام تفضل زي ما هي */}
  }

  Future<void> _handle(String raw) async {
    final code = raw.trim().toUpperCase();
    if (code.isEmpty || _busy) return;
    final now = DateTime.now();
    if (code == _lastCode && now.difference(_lastAt).inSeconds < 3) return;
    _lastCode = code;
    _lastAt = now;

    setState(() => _busy = true);

    // تحقق محلي فوري من النسخة المتخزنة
    final manifest = await widget.store.manifest(_eid);
    final row = manifest[code];
    if (row != null && (row['status'] ?? '') == 'used') {
      _show(ScanOutcome(
        status: 'used',
        message: 'التذكرة دي اتستخدمت قبل كده',
        ticket: TicketInfo(
          code: code,
          holder: (row['holder'] ?? '').toString(),
          type: (row['type'] ?? '').toString(),
          seat: (row['seat'] ?? '').toString(),
          status: 'used',
        ),
        total: _total, entered: _entered, remaining: _total - _entered,
      ));
      setState(() => _busy = false);
      return;
    }

    try {
      final device = await widget.store.deviceId();
      final r = await widget.api.check(code, _eid, device);
      final o = ScanOutcome.fromJson(r);
      if (o.isOk) {
        await widget.store.markUsed(_eid, code, DateTime.now());
        setState(() => _entered = _entered + 1);
      }
      await widget.store.addLog({
        'code': code, 'status': o.status, 'message': o.message,
        'holder': o.ticket?.holder ?? '', 'type': o.ticket?.type ?? '',
        'at': DateTime.now().toIso8601String(),
      });
      _show(o);
    } catch (_) {
      // مفيش نت: نسجّل محلياً ونزامن بعدين
      final o = ScanOutcome(
        status: 'offline',
        message: row == null ? 'أوفلاين — الكود مش في النسخة المحمّلة' : 'اتسجل أوفلاين — هيتم المزامنة',
        ticket: row == null ? null : TicketInfo(code: code, holder: (row['holder'] ?? '').toString(), type: (row['type'] ?? '').toString(), seat: (row['seat'] ?? '').toString()),
        total: _total, entered: _entered, remaining: _total - _entered,
      );
      if (row != null) {
        await widget.store.addPending({'code': code, 'scanned_at': DateTime.now().toIso8601String()});
        await widget.store.markUsed(_eid, code, DateTime.now());
        setState(() { _entered = _entered + 1; _pending = _pending + 1; });
      }
      await widget.store.addLog({'code': code, 'status': o.status, 'message': o.message, 'holder': o.ticket?.holder ?? '', 'type': o.ticket?.type ?? '', 'at': DateTime.now().toIso8601String()});
      _show(o);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _show(ScanOutcome o) {
    if (!mounted) return;
    setState(() => _out = o);
    _clear?.cancel();
    _clear = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _out = null);
    });
  }

  Future<void> _sync() async {
    final items = await widget.store.pending();
    if (items.isEmpty) return;
    setState(() => _busy = true);
    try {
      final r = await widget.api.sync(_eid, items);
      if (r['ok'] == true) {
        await widget.store.clearPending();
        await _refresh();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('اتزامن ${items.length} مسحة', style: aStyle(13, c: kBg)), backgroundColor: kOk),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('لسه مفيش نت — جرّب تاني', style: aStyle(13, c: kTxt)), backgroundColor: kBad),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.event['title'] ?? '').toString();
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: aStyle(12.5, w: FontWeight.w700), maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis),
            Text('داخل: $_entered من $_total', style: aStyle(11.5, c: kDim)),
          ],
        ),
        leading: IconButton(icon: const Icon(Icons.arrow_forward_rounded), onPressed: () => Navigator.of(context).pop()),
        actions: [
          IconButton(
            tooltip: 'اللوحة اللحظية',
            icon: const Icon(Icons.insights_rounded),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => LiveScreen(api: widget.api, store: widget.store, event: widget.event),
            )),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_pending > 0)
            GestureDetector(
              onTap: _sync,
              child: Container(
                width: double.infinity,
                color: kWarn.withValues(alpha: .16),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 18, color: kWarn),
                    const SizedBox(width: 8),
                    Expanded(child: Text('$_pending مسحة أوفلاين مستنية المزامنة — اضغط للمزامنة', style: aStyle(12.5, c: kWarn))),
                    const Icon(Icons.sync_rounded, size: 18, color: kWarn),
                  ],
                ),
              ),
            ),
          Expanded(
            child: Stack(
              children: [
                if (kIsWeb || _cam == null)
                  Container(
                    color: Colors.black,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.no_photography_rounded, size: 44, color: kDim),
                        const SizedBox(height: 10),
                        Text('الكاميرا مش متاحة هنا — استخدم الإدخال اليدوي تحت', style: aStyle(13, c: kDim), textAlign: TextAlign.center),
                      ],
                    ),
                  )
                else
                  MobileScanner(
                    controller: _cam!,
                    onDetect: (capture) {
                      for (final b in capture.barcodes) {
                        final v = b.rawValue;
                        if (v != null && v.isNotEmpty) {
                          _handle(v);
                          break;
                        }
                      }
                    },
                  ),
                // إطار المسح
                IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 220, height: 220,
                      decoration: BoxDecoration(
                        border: Border.all(color: kGold.withValues(alpha: .9), width: 3),
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ),
                if (_out != null) Positioned.fill(child: ScanResultOverlay(o: _out!, onTap: () => setState(() => _out = null))),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
            decoration: const BoxDecoration(color: kBg, border: Border(top: BorderSide(color: kLine))),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _manual,
                    textCapitalization: TextCapitalization.characters,
                    style: aStyle(14, w: FontWeight.w700),
                    decoration: const InputDecoration(hintText: 'كود التذكرة يدوي', isDense: true),
                    onSubmitted: (v) { _handle(v); _manual.clear(); },
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(92, 48), padding: const EdgeInsets.symmetric(horizontal: 18)),
                  onPressed: () { _handle(_manual.text); _manual.clear(); },
                  child: const Text('تحقق'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ScanResultOverlay extends StatelessWidget {
  final ScanOutcome o;
  final VoidCallback onTap;
  const ScanResultOverlay({super.key, required this.o, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = o.isOk ? kOk : (o.isOffline ? kWarn : kBad);
    final icon = o.isOk ? Icons.check_circle_rounded : (o.isOffline ? Icons.cloud_off_rounded : Icons.cancel_rounded);
    final head = o.isOk ? 'دخول مسموح' : (o.isOffline ? 'أوفلاين' : (o.status == 'used' ? 'اتستخدمت قبل كده' : 'مش صالحة'));
    final t = o.ticket;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: color.withValues(alpha: .96),
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 74, color: Colors.white),
            const SizedBox(height: 12),
            Text(head, style: aStyle(26, w: FontWeight.w800, c: Colors.white), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(o.message, style: aStyle(14, c: Colors.white.withValues(alpha: .92)), textAlign: TextAlign.center),
            if (t != null && (t.holder.isNotEmpty || t.type.isNotEmpty)) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.black.withValues(alpha: .18), borderRadius: BorderRadius.circular(16)),
                child: Column(
                  children: [
                    _row('الاسم', t.holder),
                    _row('نوع التذكرة', t.type),
                    if (t.seat.isNotEmpty) _row('الكرسي', t.seat),
                    _row('وقت الدخول', _time(o.at)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text('الحضور: ${o.entered} من ${o.total}', style: aStyle(13.5, w: FontWeight.w700, c: Colors.white)),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: aStyle(12.5, c: Colors.white.withValues(alpha: .8))),
            Flexible(child: Text(v, style: aStyle(13.5, w: FontWeight.w700, c: Colors.white), textAlign: TextAlign.left)),
          ],
        ),
      );

  static String _time(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final ap = d.hour < 12 ? 'ص' : 'م';
    return '$h:${d.minute.toString().padLeft(2, '0')} $ap';
  }
}
