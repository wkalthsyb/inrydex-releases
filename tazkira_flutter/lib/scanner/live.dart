import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'store.dart';
import 'theme.dart';

class LiveScreen extends StatefulWidget {
  final ScannerApi api;
  final ScannerStore store;
  final Map<String, dynamic> event;
  const LiveScreen({super.key, required this.api, required this.store, required this.event});

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> {
  Timer? _t;
  bool _busy = true;
  String? _err;
  int _total = 0, _entered = 0, _pending = 0;
  List<Map<String, dynamic>> _byType = [];
  List<Map<String, dynamic>> _recent = [];
  List<Map<String, dynamic>> _local = [];
  int get _eid => (widget.event['id'] as num).toInt();

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 10), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() { _busy = true; _err = null; });
    final local = await widget.store.log();
    final pending = await widget.store.pendingCount();
    try {
      final r = await widget.api.live(_eid);
      if (r['ok'] == true) {
        if (!mounted) return;
        setState(() {
          _total = (r['total'] ?? 0) as int;
          _entered = (r['entered'] ?? 0) as int;
          _byType = ((r['by_type'] ?? []) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _recent = ((r['recent'] ?? []) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _local = local.take(12).toList();
          _pending = pending;
          _err = null;
        });
      } else {
        if (!mounted) return;
        setState(() => _err = (r['error'] ?? 'مش مسموح').toString());
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _err = 'أوفلاين — الأرقام دي آخر حاجة معروفة';
        _local = local.take(12).toList();
        _pending = pending;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final remaining = (_total - _entered).clamp(0, 1 << 30);
    return Scaffold(
      appBar: AppBar(
        title: Text('اللوحة اللحظية', style: aStyle(17, w: FontWeight.w700)),
        leading: IconButton(icon: const Icon(Icons.arrow_forward_rounded), onPressed: () => Navigator.of(context).pop()),
        actions: [IconButton(onPressed: () => _load(), icon: const Icon(Icons.refresh_rounded))],
      ),
      body: RefreshIndicator(
        color: kGold,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text((widget.event['title'] ?? '').toString(), style: aStyle(15, w: FontWeight.w700)),
            const SizedBox(height: 12),
            Row(children: [
              _stat('إجمالي التذاكر', _total, kTxt),
              const SizedBox(width: 10),
              _stat('دخلوا', _entered, kOk),
              const SizedBox(width: 10),
              _stat('فاضل', remaining, kGold),
            ]),
            if (_err != null)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kWarn.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
                child: Text(_err!, style: aStyle(12.5, c: kWarn)),
              ),
            if (_pending > 0)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kWarn.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
                child: Text('$_pending مسحة أوفلاين لسه متزامنتش', style: aStyle(12.5, c: kWarn)),
              ),
            if (_byType.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text('حسب نوع التذكرة', style: aStyle(14, w: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final t in _byType)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLine)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text((t['name'] ?? '').toString(), style: aStyle(13)),
                      Text('${t['entered']} / ${t['total']}', style: aStyle(13, w: FontWeight.w700, c: kGold)),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 18),
            Text('آخر المسحات', style: aStyle(14, w: FontWeight.w700)),
            const SizedBox(height: 8),
            if (_recent.isEmpty && _local.isEmpty)
              Text('لسه مفيش مسحات', style: aStyle(12.5, c: kDim)),
            for (final r in (_recent.isNotEmpty ? _recent : _local))
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLine)),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, size: 18, color: kOk),
                    const SizedBox(width: 8),
                    Expanded(child: Text((r['holder'] ?? r['code'] ?? '').toString(), style: aStyle(13, w: FontWeight.w600))),
                    Text((r['type'] ?? '').toString(), style: aStyle(12, c: kDim)),
                    const SizedBox(width: 8),
                    Text(_time((r['at'] ?? '').toString()), style: aStyle(11.5, c: kDim)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, int v, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: kLine)),
          child: Column(
            children: [
              Text('$v', style: aStyle(24, w: FontWeight.w800, c: c)),
              const SizedBox(height: 2),
              Text(label, style: aStyle(11.5, c: kDim)),
            ],
          ),
        ),
      );

  String _time(String iso) {
    try {
      final d = DateTime.parse(iso).toLocal();
      final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
      return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'ص' : 'م'}';
    } catch (_) {
      return '';
    }
  }
}
