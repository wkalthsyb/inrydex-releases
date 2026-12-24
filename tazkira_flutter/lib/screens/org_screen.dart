import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/session.dart';
import '../core/theme.dart';
import 'org_profile_screen.dart';
import 'org_event_form.dart';
import 'payout_screen.dart';
import 'seats_admin_screen.dart';

/// لوحة المنظّم جوه نفس التطبيق: أرقامه، فعالياته، آخر المبيعات
class OrgScreen extends StatefulWidget {
  const OrgScreen({super.key});

  @override
  State<OrgScreen> createState() => _OrgScreenState();
}

class _OrgScreenState extends State<OrgScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _stats = {};
  Map<String, dynamic> _profile = {};
  Map<String, dynamic>? _org;
  List<Map<String, dynamic>> _events = [];
  List<Map<String, dynamic>> _orders = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await Api.instance.get('org');
      Map<String, dynamic> prof = {};
      try {
        final pr = await Api.instance.get('org/profile');
        prof = (pr['profile'] as Map).cast<String, dynamic>();
      } catch (_) {}
      final ev = await Api.instance.get('org/events');
      final or = await Api.instance.get('org/orders');
      setState(() {
        _stats = (d['stats'] as Map?)?.cast<String, dynamic>() ?? {};
        _profile = prof;
        _org = (d['org'] as Map?)?.cast<String, dynamic>();
        _events = ((ev['events'] as List?) ?? []).map((e) => (e as Map).cast<String, dynamic>()).toList();
        _orders = ((or['orders'] as List?) ?? []).map((e) => (e as Map).cast<String, dynamic>()).toList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: c.bad)),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _load, child: const Text('جرّب تاني')),
            ],
          ),
        ),
      );
    }
    final verified = _org?['verified'] == true || _org?['status'] == 'verified';
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          Row(
            children: [
              Expanded(child: Text('لوحتي', style: Theme.of(context).textTheme.titleLarge)),
              TextButton.icon(
                onPressed: () async {
                  final ok = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => const OrgEventForm()),
                  );
                  if (ok == true) _load();
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('فعالية جديدة'),
              ),
              IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.line),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: c.card2,
                  child: (_profile['logo'] ?? '').toString().isNotEmpty
                      ? ClipOval(child: CachedNetworkImage(imageUrl: _profile['logo'].toString(), width: 44, height: 44, fit: BoxFit.cover))
                      : Icon(Icons.storefront, size: 20, color: c.dim),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((_profile['company'] ?? _org?['company'] ?? '').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                      Text('${_profile['phone'] ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: c.dim2)),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final ok = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(builder: (_) => const OrgProfileScreen()),
                    );
                    if (ok == true) _load();
                  },
                  child: const Text('تعديل'),
                ),
                IconButton(
                  tooltip: 'شارك صفحتك',
                  onPressed: () async {
                    final pub = (_profile['public_url'] ?? _org?['public_url'] ?? '').toString();
                    if (pub.isEmpty) return;
                    try {
                      await Share.share('${(_profile['company'] ?? _org?['company'] ?? '').toString()}\n$pub');
                    } catch (_) {}
                  },
                  icon: const Icon(Icons.share, size: 18),
                ),
              ],
            ),
          ),
          if (!verified) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.card2,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.line),
              ),
              child: Row(
                children: [
                  Icon(Icons.hourglass_top, size: 18, color: c.dim),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('حسابك تحت المراجعة — تقدر تنشر فعاليات بعد الموافقة. أرقامك وفعالياتك تحت زي ما هي.',
                        style: TextStyle(fontSize: 12.5, color: c.dim)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              _kpi(context, 'المبيعات', money((_stats['sales'] ?? 0).toDouble()), '${_stats['orders'] ?? 0} طلب مدفوع'),
              const SizedBox(width: 10),
              _kpi(context, 'تذاكر مباعة', '${_stats['tickets'] ?? 0}', 'من ${_stats['capacity'] ?? 0}'),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _kpi(context, 'الرصيد المتاح', money((_stats['balance'] ?? 0).toDouble()), 'بعد العمولة'),
              const SizedBox(width: 10),
              _kpi(context, 'الحضور الفعلي', '${_stats['attended'] ?? 0}', 'دخلوا بالباركود'),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _export('xlsx'),
                  icon: const Icon(Icons.grid_on, size: 18),
                  label: const Text('تصدير Excel'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _export('pdf'),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('تصدير PDF'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PayoutsScreen()),
                  ),
                  icon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                  label: const Text('الأرباح'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SeatsAdminScreen()),
                  ),
                  icon: const Icon(Icons.event_seat_outlined, size: 18),
                  label: const Text('حجب الكراسي'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text('فعالياتي', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800, fontSize: 15, color: c.txt)),
          const SizedBox(height: 8),
          if (_events.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text('مفيش فعاليات لسه — اعمل فعاليتك من لوحة التحكم على الكمبيوتر.',
                  style: TextStyle(fontSize: 12.5, color: c.dim)),
            )
          else
            ..._events.map((e) {
              final sold = (e['sold'] ?? 0) as int;
              final cap = (e['capacity'] ?? 0) as int;
              final pct = cap > 0 ? (sold / cap) : 0.0;
              return InkWell(
                onTap: () async {
                  final ok = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => OrgEventForm(id: (e['id'] as num).toInt())),
                  );
                  if (ok == true) _load();
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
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
                        Expanded(
                          child: Text(e['title'].toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                        ),
                        Text(money((e['revenue'] ?? 0).toDouble()),
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: c.acc)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text((e['starts_at_ar'] ?? '').toString(), style: TextStyle(fontSize: 11.5, color: c.dim)),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(value: pct.clamp(0.0, 1.0), minHeight: 6, backgroundColor: c.card2),
                    ),
                    const SizedBox(height: 4),
                    Text('$sold من $cap تذكرة', style: TextStyle(fontSize: 11, color: c.dim2)),
                  ],
                ),
              ),
              );
            }),
          const SizedBox(height: 10),
          Text('آخر المبيعات', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800, fontSize: 15, color: c.txt)),
          const SizedBox(height: 8),
          if (_orders.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text('مفيش مبيعات لسه.', style: TextStyle(fontSize: 12.5, color: c.dim)),
            )
          else
            ..._orders.take(12).map((o) {
              final ok = o['status'] == 'paid';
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
                          Text('${o['buyer']} · ${o['code']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                          Text('${o['event']} · ${o['at_ar']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: c.dim2)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(money((o['total'] ?? 0).toDouble()),
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: ok ? c.ok : c.dim)),
                        Text(ok ? 'مدفوع' : 'مش مكتمل', style: TextStyle(fontSize: 10.5, color: ok ? c.ok : c.dim2)),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _export(String type) async {
    final t = Api.instance.token ?? '';
    final url = '${ApiConfig.v1}/org/export?type=$type&token=$t';
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Widget _kpi(BuildContext context, String label, String value, String sub) {
    final c = context.c;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: c.dim)),
            const SizedBox(height: 4),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontFamily: 'Cairo', fontSize: 17, fontWeight: FontWeight.w800, color: c.txt)),
            Text(sub, style: TextStyle(fontSize: 10.5, color: c.dim2)),
          ],
        ),
      ),
    );
  }
}
