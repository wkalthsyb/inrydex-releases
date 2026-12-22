import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../data/local_db.dart';
import '../models/models.dart';
import 'ticket_screen.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  List<OrderItem> _orders = [];
  bool _loading = true;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    // الأول من الجهاز (يشتغل أوفلاين)
    final local = await LocalDb.orders();
    if (mounted) setState(() => _orders = local);
    if (!Session.instance.loggedIn) {
      if (mounted) setState(() {
        _loading = false;
        _offline = false;
      });
      return;
    }
    try {
      final res = await Api.instance.get('orders');
      final list = ((res['orders'] as List?) ?? [])
          .map((o) => OrderItem.fromJson((o as Map).cast<String, dynamic>()))
          .toList();
      await LocalDb.saveOrders(list);
      if (mounted) {
        setState(() {
          _orders = list;
          _loading = false;
          _offline = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _offline = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (!Session.instance.loggedIn) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.confirmation_number_outlined, size: 48, color: c.dim2),
              const SizedBox(height: 12),
              Text('سجّل دخولك عشان تشوف تذاكرك', style: TextStyle(color: c.dim)),
              const SizedBox(height: 6),
              Text('تذاكرك بتتخزن على الموبايل وتشتغل من غير نت',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: c.dim2)),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      color: c.acc,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Row(
            children: [
              Text('تذاكري', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              if (_offline)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: c.card2,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: c.line),
                  ),
                  child: Text('أوفلاين', style: TextStyle(fontSize: 10.5, color: c.dim)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (_loading && _orders.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator(color: c.acc)),
            )
          else if (_orders.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 60),
              child: Column(
                children: [
                  Icon(Icons.event_busy_outlined, size: 44, color: c.dim2),
                  const SizedBox(height: 10),
                  Text('مفيش تذاكر لسه', style: TextStyle(color: c.dim)),
                ],
              ),
            )
          else
            for (final o in _orders) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: (o.status == 'paid' ? c.ok : c.warn).withOpacity(0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            statusAr(o.status),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: o.status == 'paid' ? c.ok : c.warn,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(o.code, style: TextStyle(fontSize: 11, color: c.dim2, fontFamily: 'Cairo')),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(o.event.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(o.event.startsAtAr, style: TextStyle(fontSize: 12, color: c.dim)),
                    Text(o.event.venueLine, style: TextStyle(fontSize: 12, color: c.dim2)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final t in o.tickets)
                          GestureDetector(
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => TicketScreen(ticketCode: t.code),
                            )),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: c.acc.withOpacity(0.12),
                                border: Border.all(color: c.acc.withOpacity(0.3)),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.qr_code_2, size: 15, color: c.acc),
                                  const SizedBox(width: 4),
                                  Text(
                                    t.seat == null ? t.type : '${t.type} · ${t.seat}',
                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.acc),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}
