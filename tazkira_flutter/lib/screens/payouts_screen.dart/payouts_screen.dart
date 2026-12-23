import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/format.dart';
import '../core/theme.dart';

/// الأرباح: الرصيد + طلب تحويل + سجل التحويلات + الاسترجاعات
class PayoutsScreen extends StatefulWidget {
  const PayoutsScreen({super.key});

  @override
  State<PayoutsScreen> createState() => _PayoutsScreenState();
}

class _PayoutsScreenState extends State<PayoutsScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _payouts = [];
  List<Map<String, dynamic>> _refunds = [];
  final _amount = TextEditingController();
  final _bank = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    _bank.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await Api.instance.get('org/payouts');
      final r = await Api.instance.get('org/refunds');
      setState(() {
        _stats = (p['stats'] as Map?)?.cast<String, dynamic>() ?? {};
        _payouts = ((p['payouts'] as List?) ?? []).map((e) => (e as Map).cast<String, dynamic>()).toList();
        _refunds = ((r['refunds'] as List?) ?? []).map((e) => (e as Map).cast<String, dynamic>()).toList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _request() async {
    final amt = double.tryParse(_amount.text.trim()) ?? 0;
    if (amt < 100) {
      _snack('أقل مبلغ للتحويل ١٠٠ جنيه');
      return;
    }
    setState(() => _busy = true);
    try {
      await Api.instance.post('org/payouts', {
        'amount': amt,
        if (_bank.text.trim().isNotEmpty) 'bank': _bank.text.trim(),
      });
      _amount.clear();
      _snack('تم إرسال طلب التحويل');
      await _load();
    } catch (e) {
      _snack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _decide(int id, String act) async {
    setState(() => _busy = true);
    try {
      await Api.instance.post('org/refunds/$id', {'act': act});
      _snack(act == 'approve' ? 'تم قبول الاسترجاع' : 'تم رفض الاسترجاع');
      await _load();
    } catch (e) {
      _snack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  String _statusAr(String s) {
    switch (s) {
      case 'requested':
        return 'طلب جديد';
      case 'paid':
        return 'اتحوّل';
      case 'processing':
        return 'قيد التنفيذ';
      case 'rejected':
        return 'مرفوض';
      case 'approved':
        return 'مقبول';
      case 'pending':
        return 'مستني قرار';
      default:
        return s;
    }
  }

  Color _tone(String s, AppColors c) {
    if (s == 'paid' || s == 'approved') return c.ok;
    if (s == 'rejected') return c.bad;
    if (s == 'pending' || s == 'requested') return c.warn;
    return c.dim;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      appBar: AppBar(title: const Text('الأرباح والتحويلات')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                if (_error != null) ...[
                  Text(_error!, style: TextStyle(color: c.bad, fontSize: 12.5)),
                  const SizedBox(height: 10),
                ],
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('الرصيد المتاح', style: TextStyle(color: c.dim, fontSize: 12.5)),
                      const SizedBox(height: 4),
                      Text(
                        money((_stats['balance'] ?? 0).toDouble()),
                        style: TextStyle(color: c.acc, fontSize: 26, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'المبيعات ${money((_stats['sales'] ?? 0).toDouble())} · '
                        'العمولة ${(_stats['pct'] ?? 0)}% · '
                        'اتحوّل ${money((_stats['withdrawn'] ?? 0).toDouble())}',
                        style: TextStyle(color: c.dim, fontSize: 11.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'مدة التحويل: ${_stats['transfer_days'] ?? ''} أيام عمل',
                        style: TextStyle(color: c.dim2, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text('طلب تحويل', style: TextStyle(color: c.txt, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                TextField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'المبلغ (جنيه)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _bank,
                  decoration: const InputDecoration(labelText: 'وسيلة التحويل (بنك/محفظة) — اختياري'),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _busy ? null : _request,
                    child: const Text('أرسل طلب التحويل'),
                  ),
                ),
                const SizedBox(height: 18),
                Text('سجل التحويلات', style: TextStyle(color: c.txt, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                if (_payouts.isEmpty)
                  Text('مفيش تحويلات لسه', style: TextStyle(color: c.dim, fontSize: 12.5))
                else
                  ..._payouts.map((p) => _row(
                        c,
                        title: money((p['amount'] ?? 0).toDouble()),
                        sub: '${_statusAr((p['status'] ?? '').toString())} · ${p['created_at'] ?? ''}',
                        tone: _tone((p['status'] ?? '').toString(), c),
                      )),
                const SizedBox(height: 18),
                Text('طلبات الاسترجاع', style: TextStyle(color: c.txt, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                if (_refunds.isEmpty)
                  Text('مفيش طلبات استرجاع', style: TextStyle(color: c.dim, fontSize: 12.5))
                else
                  ..._refunds.map((r) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: c.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: c.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${r['order_code']} · ${r['buyer']}',
                                    style: TextStyle(color: c.txt, fontSize: 13, fontWeight: FontWeight.w600),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(money((r['amount'] ?? 0).toDouble()),
                                    style: TextStyle(color: c.acc, fontSize: 13, fontWeight: FontWeight.w700)),
                              ],
                            ),
                            Text('${r['event']} · ${r['at_ar'] ?? ''}',
                                style: TextStyle(color: c.dim, fontSize: 11.5), overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 8),
                            if ((r['status'] ?? '') == 'pending')
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton(
                                      onPressed: _busy ? null : () => _decide(r['id'] as int, 'approve'),
                                      child: const Text('موافقة'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: _busy ? null : () => _decide(r['id'] as int, 'reject'),
                                      child: const Text('رفض'),
                                    ),
                                  ),
                                ],
                              )
                            else
                              Text(_statusAr((r['status'] ?? '').toString()),
                                  style: TextStyle(color: _tone((r['status'] ?? '').toString(), c), fontSize: 12)),
                          ],
                        ),
                      )),
              ],
            ),
    );
  }

  Widget _row(AppColors c, {required String title, required String sub, required Color tone}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: c.txt, fontSize: 13.5, fontWeight: FontWeight.w700)),
                Text(sub, style: TextStyle(color: c.dim, fontSize: 11.5)),
              ],
            ),
          ),
          Container(width: 8, height: 8, decoration: BoxDecoration(color: tone, shape: BoxShape.circle)),
        ],
      ),
    );
  }
}
