import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../widgets/seat_map.dart';
import 'ticket_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final EvDetail detail;
  final List<SeatHit> seats;
  final Map<int, int> qty;
  const CheckoutScreen({super.key, required this.detail, required this.seats, required this.qty});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _coupon = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final u = Session.instance.user;
    if (u != null) {
      _name.text = (u['name'] ?? '').toString();
      _phone.text = (u['phone'] ?? '').toString();
      _email.text = (u['email'] ?? '').toString();
    }
  }

  double get _subtotal {
    var t = 0.0;
    for (final s in widget.seats) {
      t += s.price;
    }
    for (final e in widget.qty.entries) {
      final type = widget.detail.types.firstWhere((x) => x.id == e.key, orElse: () => EvType(id: 0, name: '', price: 0));
      t += type.price * e.value;
    }
    return t;
  }

  int get _count => widget.seats.length + widget.qty.values.fold(0, (a, b) => a + b);

  Future<void> _place() async {
    if (_name.text.trim().length < 3 || _phone.text.trim().length < 8) {
      setState(() => _error = 'اكتب الاسم ورقم الموبايل صح');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await Api.instance.post('order', {
        'event_id': widget.detail.event.id,
        'seats': widget.seats.map((s) => s.id).toList(),
        'qty': widget.qty.map((k, v) => MapEntry(k.toString(), v)),
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'email': _email.text.trim(),
        'coupon': _coupon.text.trim(),
      });
      final code = res['code'].toString();
      final tickets = ((res['tickets'] as List?) ?? []).cast<Map>();
      // الدفع (تجريبي دلوقتي — كاشير لما المفاتيح تتسجل)
      Map<String, dynamic> payRes;
      try {
        payRes = await Api.instance.post('pay', {'code': code});
      } catch (e) {
        payRes = {'paid': false};
      }
      if (!mounted) return;
      setState(() => _busy = false);
      if (payRes['paid'] == true && tickets.isNotEmpty) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => TicketScreen(ticketCode: tickets.first['code'].toString()),
        ));
      } else {
        Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => TicketScreen(ticketCode: tickets.isEmpty ? '' : tickets.first['code'].toString(), payUrl: payRes['pay_url']?.toString()),
        ));
      }
    } catch (e) {
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      appBar: AppBar(
        title: const Text('إتمام الحجز'),
        leading: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: () => Navigator.of(context).pop()),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.detail.event.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text('${widget.detail.event.startsAtAr}', style: TextStyle(fontSize: 12, color: c.dim)),
                  const SizedBox(height: 3),
                  Text(widget.detail.event.venueLine, style: TextStyle(fontSize: 12, color: c.dim2)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final s in widget.seats)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: c.acc.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('${s.section} · ${s.label}',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.acc)),
                        ),
                      for (final e in widget.qty.entries)
                        Builder(builder: (_) {
                          final t = widget.detail.types.firstWhere((x) => x.id == e.key,
                              orElse: () => EvType(id: 0, name: '', price: 0));
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(8)),
                            child: Text('${t.name} × ${e.value}', style: TextStyle(fontSize: 11.5, color: c.dim)),
                          );
                        }),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'الاسم بالكامل')),
            const SizedBox(height: 10),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'رقم الموبايل'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'البريد الإلكتروني (اختياري)'),
            ),
            const SizedBox(height: 10),
            TextField(controller: _coupon, decoration: const InputDecoration(labelText: 'كود خصم (اختياري)')),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.line),
              ),
              child: Column(
                children: [
                  _row(context, 'التذاكر ($_count)', money(_subtotal)),
                  const SizedBox(height: 6),
                  _row(context, 'رسوم الخدمة', money(22.5 * _count)),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Divider(color: c.line, height: 1),
                  ),
                  _row(context, 'الإجمالي', money(_subtotal + 22.5 * _count), bold: true),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: c.bad, fontSize: 12.5)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _place,
              child: _busy
                  ? const SizedBox(
                      height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text('ادفع ${money(_subtotal + 22.5 * _count)}'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value, {bool bold = false}) {
    final c = context.c;
    return Row(
      children: [
        Text(label, style: TextStyle(fontSize: 12.5, color: c.dim)),
        const Spacer(),
        Text(value,
            style: TextStyle(
              fontSize: bold ? 15 : 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: bold ? c.acc : c.txt,
              fontFamily: 'Cairo',
            )),
      ],
    );
  }
}
