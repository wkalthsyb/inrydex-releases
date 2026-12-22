import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../data/local_db.dart';

class TicketScreen extends StatefulWidget {
  final String ticketCode;
  final String? payUrl;
  const TicketScreen({super.key, required this.ticketCode, this.payUrl});

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  Map<String, dynamic>? _data;
  bool _offline = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.ticketCode.isEmpty) {
      setState(() => _loading = false);
      return;
    }
    try {
      final res = await Api.instance.get('ticket/${widget.ticketCode}');
      final t = (res['ticket'] as Map).cast<String, dynamic>();
      if (mounted) setState(() {
        _data = t;
        _loading = false;
      });
    } catch (_) {
      final local = await LocalDb.ticket(widget.ticketCode);
      if (mounted) {
        setState(() {
          _data = local == null
              ? null
              : {
                  'code': local['code'],
                  'status': local['status'],
                  'seat': local['seat'],
                  'type': local['type'],
                  'event': {
                    'title': local['event_title'],
                    'starts_at_ar': local['starts_at'],
                    'venue_line': '${local['venue']}، ${local['city']}',
                    'address': local['address'],
                    'dirs_url': local['dirs_url'],
                  },
                };
          _offline = true;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = _data;
    return Scaffold(
      appBar: AppBar(
        title: const Text('تذكرتك'),
        leading: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: () => Navigator.of(context).pop()),
      ),
      body: SafeArea(
        child: _loading
            ? Center(child: CircularProgressIndicator(color: c.acc))
            : t == null
                ? Center(child: Text('التذكرة مش موجودة', style: TextStyle(color: c.dim)))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                    children: [
                      if (widget.payUrl != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: c.warn.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: c.warn.withOpacity(0.35)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('الطلب لسه ما اتدفعش',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: c.warn, fontSize: 13)),
                              const SizedBox(height: 8),
                              OutlinedButton(
                                onPressed: () => launchUrl(Uri.parse(widget.payUrl!),
                                    mode: LaunchMode.externalApplication),
                                child: const Text('كمّل الدفع'),
                              ),
                            ],
                          ),
                        ),
                      if (_offline)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text('أوفلاين — دي نسخة محفوظة على الموبايل',
                              style: TextStyle(fontSize: 11, color: c.dim2)),
                        ),
                      Container(
                        decoration: BoxDecoration(
                          color: c.card,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: c.line),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                  colors: [c.acc, c.acc2],
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${t['type'] ?? ''}${t['seat'] != null ? ' · مقعد ${t['seat']}' : ''}',
                                    style: TextStyle(fontSize: 12, color: c.accTxt.withOpacity(0.85)),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    (t['event']?['title'] ?? '').toString(),
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: c.accTxt,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    (t['event']?['starts_at_ar'] ?? '').toString(),
                                    style: TextStyle(fontSize: 12, color: c.accTxt.withOpacity(0.9)),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: QrImageView(
                                      data: (t['code'] ?? '').toString(),
                                      version: QrVersions.auto,
                                      size: 210,
                                      gapless: true,
                                      errorCorrectionLevel: QrErrorCorrectLevel.M,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    (t['code'] ?? '').toString(),
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.5,
                                      color: c.txt,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text('ادخل بيه على البوابة — بيشتغل مرة واحدة',
                                      style: TextStyle(fontSize: 11, color: c.dim2)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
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
                            Row(
                              children: [
                                Icon(Icons.place_outlined, size: 17, color: c.acc),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    (t['event']?['venue_line'] ?? '').toString(),
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                            if ((t['event']?['address'] ?? '').toString().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text((t['event']!['address']).toString(),
                                  style: TextStyle(fontSize: 11.5, color: c.dim2)),
                            ],
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () {
                                final u = (t['event']?['dirs_url'] ?? '').toString();
                                if (u.isNotEmpty) launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
                              },
                              icon: const Icon(Icons.directions, size: 18),
                              label: const Text('الاتجاهات'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
