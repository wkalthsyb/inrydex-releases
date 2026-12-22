import 'package:flutter/material.dart';
import '../core/theme.dart';

/// نفس قواعد رسم الخريطة على الموقع (seatmap.js)
const double kCell = 22;
const double kGap = 5;
const double kAisle = 20;
const double kRowGap = 6;
const double kGut = 30;
const double kHead = 34;
const double kSecGap = 18;
const double kPad = 12;

class SeatRow {
  final String l;
  final List<int> ids;
  final String st;
  SeatRow(this.l, this.ids, this.st);

  factory SeatRow.fromJson(Map<String, dynamic> j) => SeatRow(
        (j['l'] ?? 'A').toString(),
        ((j['ids'] as List?) ?? []).map((e) => e as int).toList(),
        (j['st'] ?? '').toString(),
      );

  void setStatuses(String s) => _st = s;
  String _st = '';
  String get statuses => _st.isEmpty ? st : _st;
}

class SeatSection {
  final int id;
  final String name;
  final double price;
  final List<int> gaps;
  final List<SeatRow> rows;
  SeatSection(this.id, this.name, this.price, this.gaps, this.rows);

  factory SeatSection.fromJson(Map<String, dynamic> j) => SeatSection(
        j['id'] as int? ?? 0,
        (j['name'] ?? '').toString(),
        (j['price'] as num?)?.toDouble() ?? 0,
        ((j['gaps'] as List?) ?? []).map((e) => (e as num).toInt()).toList(),
        ((j['rows'] as List?) ?? [])
            .map((r) => SeatRow.fromJson((r as Map).cast<String, dynamic>()))
            .toList(),
      );
}

class SeatHit {
  final int id;
  final String label;
  final String section;
  final double price;
  final String status;
  SeatHit(this.id, this.label, this.section, this.price, this.status);
}

class _SeatRect {
  final int id;
  final double x, y;
  final String label, status;
  final int section;
  final String sectionName;
  final double price;
  _SeatRect(this.id, this.x, this.y, this.label, this.status, this.section, this.sectionName, this.price);
}

class _SecLayout {
  final SeatSection s;
  final double y0;
  final double rowW;
  final double blockLeft, blockRight;
  final List<_SeatRect> seats = [];
  final List<Map<String, dynamic>> labels = [];
  double y1 = 0;
  _SecLayout(this.s, this.y0, this.rowW, this.blockLeft, this.blockRight);
}

class SeatMapController {
  _SeatMapState? _state;
  void fit() => _state?.fit(force: true);
  void zoomBy(double f) => _state?.zoomBy(f);
  void focus(int sectionId) => _state?.focusSection(sectionId);
}

class SeatMap extends StatefulWidget {
  final List<SeatSection> sections;
  final Set<int> selected;
  final void Function(SeatHit) onTapSeat;
  final void Function(String)? onWarn;
  final SeatMapController? controller;
  final bool interactive;

  const SeatMap({
    super.key,
    required this.sections,
    required this.selected,
    required this.onTapSeat,
    this.onWarn,
    this.controller,
    this.interactive = true,
  });

  @override
  State<SeatMap> createState() => _SeatMapState();
}

class _SeatMapState extends State<SeatMap> {
  double _z = 1, _tx = 0, _ty = 0;
  double _w = 1, _h = 1;
  double _baseZ = 1;
  bool _touched = false;
  bool _fitted = false;

  List<_SecLayout> _secs = [];
  List<_SeatRect> _all = [];
  double _cw = 200, _ch = 50;

  double _startZ = 1, _startTx = 0, _startTy = 0;
  Offset? _startFocal;

  @override
  void initState() {
    super.initState();
    _layout();
    widget.controller?._state = this;
  }

  @override
  void didUpdateWidget(covariant SeatMap old) {
    super.didUpdateWidget(old);
    widget.controller?._state = this;
    if (old.sections != widget.sections) {
      _layout();
      _fitted = false;
    }
  }

  void _layout() {
    final metas = <Map<String, dynamic>>[];
    for (final s in widget.sections) {
      var cols = 0;
      for (final r in s.rows) {
        if (r.ids.length > cols) cols = r.ids.length;
      }
      var aisles = 0;
      for (final g in s.gaps) {
        if (g > 0 && g < cols) aisles++;
      }
      final rowW = cols * kCell + (cols > 1 ? (cols - 1) * kGap : 0) + aisles * kAisle;
      metas.add({'s': s, 'rowW': rowW});
    }
    var W = 200.0;
    for (final m in metas) {
      final rw = m['rowW'] as double;
      final w = kPad * 2 + kGut + rw;
      if (w > W) W = w;
    }

    _secs = [];
    _all = [];
    var y = kPad;
    for (final m in metas) {
      final s = m['s'] as SeatSection;
      final rowW = m['rowW'] as double;
      final blockW = rowW + kGut;
      final blockLeft = ((W - blockW) / 2).roundToDouble();
      final sec = _SecLayout(s, y, rowW, blockLeft, blockLeft + blockW);
      y += kHead;
      final seatRight = blockLeft + rowW;
      for (var ri = 0; ri < s.rows.length; ri++) {
        final r = s.rows[ri];
        for (var i = 0; i < r.ids.length; i++) {
          var extra = 0.0;
          for (final g in s.gaps) {
            if (g <= i) extra += kAisle;
          }
          final x = seatRight - (i * (kCell + kGap) + extra) - kCell;
          final st = i < r.statuses.length ? r.statuses[i] : 'a';
          final rec = _SeatRect(r.ids[i], x, y, '${r.l}${i + 1}', st, s.id, s.name, s.price);
          sec.seats.add(rec);
          _all.add(rec);
        }
        sec.labels.add({'l': r.l, 'y': y + kCell / 2, 'x': seatRight + kGut / 2});
        y += kCell + kRowGap;
      }
      sec.y1 = y - kRowGap + 4;
      y = sec.y1 + kSecGap;
      _secs.add(sec);
    }
    _cw = W;
    _ch = y;
  }

  void fit({bool force = false}) {
    if (_w <= 1) return;
    final minZ = force ? 0.15 : 0.3;
    var z = (_w - 10) / _cw;
    final zh = (_h - 10) / _ch;
    if (zh < z) z = zh;
    if (z < minZ) z = minZ;
    if (z > 1.6) z = 1.6;
    _z = z;
    _baseZ = z;
    final cw = _cw * z;
    _tx = cw > _w + 1 ? (_w - cw) : (_w - cw) / 2;
    _ty = _ch * z < _h ? (_h - _ch * z) / 2 : 6;
    setState(() {});
  }

  void zoomBy(double f) {
    _touched = true;
    _zoomAt(Offset(_w / 2, _h / 2), f);
  }

  void _zoomAt(Offset p, double f) {
    final nz = (_z * f).clamp(0.2, 3.5);
    final k = nz / _z;
    _tx = p.dx - (p.dx - _tx) * k;
    _ty = p.dy - (p.dy - _ty) * k;
    _z = nz;
    setState(() {});
  }

  void focusSection(int id) {
    _touched = true;
    _SecLayout? sec;
    for (final s in _secs) {
      if (s.s.id == id) sec = s;
    }
    if (sec == null) return;
    final bw = (sec.blockRight - sec.blockLeft);
    var z = (_w - 20) / bw;
    if (z < 0.25) z = 0.25;
    if (z > 1.5) z = 1.5;
    _z = z;
    _tx = bw * z > _w - 8 ? (_w - 8 - sec.blockRight * z) : (_w - _cw * z) / 2;
    _ty = 18 - sec.y0 * z;
    setState(() {});
  }

  SeatHit? _hit(Offset local) {
    final lx = (local.dx - _tx) / _z;
    final ly = (local.dy - _ty) / _z;
    final pad = 3 / _z;
    for (final s in _all) {
      if (lx >= s.x - pad && lx <= s.x + kCell + pad && ly >= s.y - pad && ly <= s.y + kCell + pad) {
        return SeatHit(s.id, s.label, s.sectionName, s.price, s.status);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, cons) {
      final first = _w <= 1;
      _w = cons.maxWidth;
      _h = cons.maxHeight;
      if (first || (!_fitted && !_touched)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _fitted = true;
            fit();
          }
        });
      }
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: widget.interactive
            ? (d) {
                final hit = _hit(d.localPosition);
                if (hit != null) widget.onTapSeat(hit);
              }
            : null,
        onScaleStart: widget.interactive
            ? (d) {
                _touched = true;
                _startZ = _z;
                _startTx = _tx;
                _startTy = _ty;
                _startFocal = d.localFocalPoint;
              }
            : null,
        onScaleUpdate: widget.interactive
            ? (d) {
                if (d.pointerCount >= 2) {
                  final nz = (_startZ * d.scale).clamp(0.2, 3.5);
                  final k = nz / _startZ;
                  final f = _startFocal ?? d.localFocalPoint;
                  _tx = f.dx - (f.dx - _startTx) * k;
                  _ty = f.dy - (f.dy - _startTy) * k;
                  _z = nz;
                  setState(() {});
                } else {
                  _tx = _startTx + (d.localFocalPoint.dx - (_startFocal?.dx ?? d.localFocalPoint.dx));
                  _ty = _startTy + (d.localFocalPoint.dy - (_startFocal?.dy ?? d.localFocalPoint.dy));
                  setState(() {});
                }
              }
            : null,
        child: CustomPaint(
          size: Size(cons.maxWidth, cons.maxHeight),
          painter: _SeatPainter(
            secs: _secs,
            z: _z,
            tx: _tx,
            ty: _ty,
            selected: widget.selected,
            c: context.c,
          ),
        ),
      );
    });
  }
}

class _SeatPainter extends CustomPainter {
  final List<_SecLayout> secs;
  final double z, tx, ty;
  final Set<int> selected;
  final AppColors c;

  _SeatPainter({
    required this.secs,
    required this.z,
    required this.tx,
    required this.ty,
    required this.selected,
    required this.c,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(tx, ty);
    canvas.scale(z);
    final lw = 1 / z;

    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()..style = PaintingStyle.stroke..strokeWidth = lw;

    for (final sec in secs) {
      // عنوان القسم
      final tp = TextPainter(
        text: TextSpan(
          text: sec.s.name,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 13 / z,
            fontWeight: FontWeight.w800,
            color: c.txt,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(canvas, Offset(sec.blockRight - tp.width, sec.y0 + 16 - tp.height / 2));

      final pp = TextPainter(
        text: TextSpan(
          text: _money(sec.s.price),
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 11.5 / z,
            fontWeight: FontWeight.w700,
            color: c.acc,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      pp.paint(canvas, Offset(sec.blockLeft + 4, sec.y0 + 16 - pp.height / 2));

      stroke.strokeWidth = lw;
      stroke.color = c.line.withOpacity(0.9);
      canvas.drawLine(
        Offset(sec.blockLeft + 4, sec.y0 + 26.5),
        Offset(sec.blockRight - 4, sec.y0 + 26.5),
        stroke,
      );

      for (final s in sec.seats) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(s.x, s.y, kCell, kCell),
          const Radius.circular(5),
        );
        final isSel = selected.contains(s.id);
        if (isSel) {
          fill.color = c.acc;
          canvas.drawRRect(rect, fill);
        } else if (s.status == 's' || s.status == 'r') {
          fill.color = Color.lerp(c.card2, c.txt, 0.10)!;
          canvas.drawRRect(rect, fill);
        } else if (s.status == 'b') {
          stroke.color = c.dim2.withOpacity(0.7);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(s.x + 0.5, s.y + 0.5, kCell - 1, kCell - 1),
              const Radius.circular(5),
            ),
            stroke,
          );
        } else {
          fill.color = c.card2;
          canvas.drawRRect(rect, fill);
          stroke.color = c.line;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(s.x + 0.5, s.y + 0.5, kCell - 1, kCell - 1),
              const Radius.circular(5),
            ),
            stroke,
          );
        }
      }

      // أرقام المقاعد لما نقرّب
      if (z * kCell >= 22) {
        for (final s in sec.seats) {
          if (s.status == 's' || s.status == 'r' || s.status == 'b') continue;
          final n = s.label.replaceAll(RegExp(r'^[A-Z]+'), '');
          final np = TextPainter(
            text: TextSpan(
              text: n,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 9.5 / z,
                fontWeight: FontWeight.w600,
                color: selected.contains(s.id) ? c.accTxt : c.dim2,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          np.paint(canvas, Offset(s.x + (kCell - np.width) / 2, s.y + (kCell - np.height) / 2));
        }
      }

      // حروف الصفوف
      for (final lb in sec.labels) {
        final lp = TextPainter(
          text: TextSpan(
            text: lb['l'] as String,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 10.5 / z,
              fontWeight: FontWeight.w600,
              color: c.dim2,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        lp.paint(
          canvas,
          Offset((lb['x'] as double) - lp.width / 2, (lb['y'] as double) - lp.height / 2),
        );
      }
    }
    canvas.restore();
  }

  String _money(double n) {
    final s = n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(2);
    return '$s ج.م';
  }

  @override
  bool shouldRepaint(covariant _SeatPainter old) =>
      old.z != z || old.tx != tx || old.ty != ty || old.selected != selected || old.secs != secs;
}
