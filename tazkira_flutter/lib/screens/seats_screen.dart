import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../widgets/seat_map.dart';
import 'checkout_screen.dart';

class SeatsScreen extends StatefulWidget {
  final EvDetail detail;
  const SeatsScreen({super.key, required this.detail});

  @override
  State<SeatsScreen> createState() => _SeatsScreenState();
}

class _SeatsScreenState extends State<SeatsScreen> {
  final SeatMapController _ctrl = SeatMapController();
  List<SeatSection> _sections = [];
  final Map<int, SeatHit> _selected = {};
  final Map<int, int> _qty = {};
  String? _error;
  bool _loading = true;
  int _maxSeats = 8;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!widget.detail.hasLayout) {
      setState(() => _loading = false);
      return;
    }
    try {
      final res = await Api.instance.get('layout/${widget.detail.event.id}');
      final secs = ((res['sections'] as List?) ?? [])
          .map((s) => SeatSection.fromJson((s as Map).cast<String, dynamic>()))
          .toList();
      setState(() {
        _sections = secs;
        _loading = false;
      });
      if (secs.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _ctrl.fit());
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  double get _total {
    var t = 0.0;
    for (final s in _selected.values) {
      t += s.price;
    }
    for (final e in _qty.entries) {
      final type = widget.detail.types.firstWhere((x) => x.id == e.key, orElse: () => EvType(id: 0, name: '', price: 0));
      t += type.price * e.value;
    }
    return t;
  }

  int get _count => _selected.length + _qty.values.fold(0, (a, b) => a + b);

  void _tapSeat(SeatHit hit) {
    if (hit.status == 'b') {
      _warn('المقعد ده مش متاح');
      return;
    }
    if (hit.status == 's' || hit.status == 'r') {
      _warn('المقعد ده اتحجز');
      return;
    }
    setState(() {
      if (_selected.containsKey(hit.id)) {
        _selected.remove(hit.id);
      } else {
        if (_selected.length >= _maxSeats) {
          _warn('أقصى عدد مقاعد في الطلب $_maxSeats');
          return;
        }
        _selected[hit.id] = hit;
      }
    });
  }

  void _warn(String m) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(m, style: const TextStyle(fontFamily: 'Cairo')),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final d = widget.detail;
    return Scaffold(
      appBar: AppBar(
        title: Text(d.hasLayout ? 'اختار مقعدك' : 'اختار عدد التذاكر'),
        leading: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: () => Navigator.of(context).pop()),
      ),
      body: SafeArea(
        top: false,
        child: _loading
            ? Center(child: CircularProgressIndicator(color: c.acc))
            : Column(
                children: [
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(_error!, style: TextStyle(color: c.bad)),
                    ),
                  if (d.hasLayout) Expanded(child: _mapArea(context)) else Expanded(child: _qtyArea(context)),
                  _footer(context),
                ],
              ),
      ),
    );
  }

  Widget _mapArea(BuildContext context) {
    final c = context.c;
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          height: 22,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(14), top: Radius.circular(6)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [c.acc, c.acc.withOpacity(0.25)],
            ),
          ),
          alignment: Alignment.center,
          child: Text('المرحلة', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: c.accTxt)),
        ),
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final s in _sections)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: GestureDetector(
                    onTap: () => _ctrl.focus(s.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: c.card2,
                        border: Border.all(color: c.line),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${s.name} · ${money(s.price)}',
                        style: TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w700, color: c.txt),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: SeatMap(
              sections: _sections,
              selected: _selected.keys.toSet(),
              onTapSeat: _tapSeat,
              controller: _ctrl,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              _zoomBtn(Icons.add, () => _ctrl.zoomBy(1.25)),
              const SizedBox(width: 6),
              _zoomBtn(Icons.remove, () => _ctrl.zoomBy(0.8)),
              const SizedBox(width: 6),
              TextButton(onPressed: () => _ctrl.fit(), child: const Text('ملاءمة')),
              const Spacer(),
              Text('اسحب للتحريك · اقرّب بإصبعين', style: TextStyle(fontSize: 10.5, color: c.dim2)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _zoomBtn(IconData icon, VoidCallback tap) {
    final c = context.c;
    return InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: c.card2,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, size: 18, color: c.txt),
      ),
    );
  }

  Widget _qtyArea(BuildContext context) {
    final c = context.c;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final t in widget.detail.types)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.line),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                      Text(money(t.price), style: TextStyle(fontSize: 12.5, color: c.acc)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() {
                    final v = (_qty[t.id] ?? 0) - 1;
                    if (v <= 0) {
                      _qty.remove(t.id);
                    } else {
                      _qty[t.id] = v;
                    }
                  }),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('${_qty[t.id] ?? 0}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                IconButton(
                  onPressed: () => setState(() {
                    final v = (_qty[t.id] ?? 0) + 1;
                    if (_count < _maxSeats) _qty[t.id] = v;
                  }),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _footer(BuildContext context) {
    final c = context.c;
    final chips = <Widget>[
      for (final s in _selected.values)
        Container(
          margin: const EdgeInsetsDirectional.only(end: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: c.acc.withOpacity(0.13),
            border: Border.all(color: c.acc.withOpacity(0.35)),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            '${s.label} · ${s.section}',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.acc),
          ),
        ),
    ];
    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 10 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (chips.isNotEmpty)
            SizedBox(
              height: 28,
              child: ListView(scrollDirection: Axis.horizontal, children: chips),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الإجمالي', style: TextStyle(fontSize: 11.5, color: c.dim)),
                  Text(money(_total), style: TextStyle(fontFamily: 'Cairo', fontSize: 18, fontWeight: FontWeight.w800, color: c.acc)),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: FilledButton(
                  onPressed: _count == 0
                      ? null
                      : () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => CheckoutScreen(
                              detail: widget.detail,
                              seats: _selected.values.toList(),
                              qty: Map.of(_qty),
                            ),
                          ));
                        },
                  child: const Text('كمّل الحجز'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
