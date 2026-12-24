import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import 'seats_screen.dart';
import '../widgets/map_embed.dart';
import '../widgets/share_row.dart';

class EventScreen extends StatefulWidget {
  final int eventId;
  final Ev? preview;
  const EventScreen({super.key, required this.eventId, this.preview});

  @override
  State<EventScreen> createState() => _EventScreenState();
}

class _EventScreenState extends State<EventScreen> {
  EvDetail? _detail;
  String? _error;
  final _page = PageController();

  @override
  void initState() {
    super.initState();
    _load();
    _rememberInterest();
  }

  /// بنسجّل تصنيف الفعالية اللي الزائر فتحها عشان «مقترحة ليك»
  Future<void> _rememberInterest() async {
    try {
      final cat = widget.preview?.category ?? '';
      if (cat.isEmpty) return;
      final p = await SharedPreferences.getInstance();
      final cur = (p.getString('interests') ?? '').split(',').where((e) => e.trim().isNotEmpty).toList();
      if (cur.contains(cat)) return;
      cur.add(cat);
      await p.setString('interests', cur.take(6).join(','));
    } catch (_) {}
  }

  Future<void> _load() async {
    try {
      final res = await Api.instance.get('event/${widget.eventId}');
      setState(() => _detail = EvDetail.fromJson(res));
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final d = _detail;
    final ev = d?.event ?? widget.preview;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 250,
              leading: IconButton(
                icon: const Icon(Icons.arrow_forward),
                onPressed: () => Navigator.of(context).pop(),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: d != null && d.images.isNotEmpty
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          PageView.builder(
                            controller: _page,
                            itemCount: d.images.length,
                            itemBuilder: (_, i) => CachedNetworkImage(
                              imageUrl: d.images[i],
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(color: c.card2),
                              errorWidget: (_, __, ___) => Container(color: c.card2),
                            ),
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Color(0xCC000000)],
                              ),
                            ),
                          ),
                        ],
                      )
                    : Container(color: c.card2),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (ev != null) ...[
                      Text(ev.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 23)),
                      const SizedBox(height: 6),
                      Text(ev.startsAtAr, style: TextStyle(fontSize: 13, color: c.dim)),
                      const SizedBox(height: 3),
                      Text('${ev.company} · ${ev.category}', style: TextStyle(fontSize: 12, color: c.dim2)),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(_error!, style: TextStyle(color: c.bad, fontSize: 13)),
                    ],
                    if (d != null) ...[
                      const SizedBox(height: 14),
                      if (d.description.isNotEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: c.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: c.line),
                          ),
                          child: Text(d.description, style: const TextStyle(fontSize: 13.5, height: 1.7)),
                        ),
                      const SizedBox(height: 12),
                      _venueCard(context, d, ev!),
                      const SizedBox(height: 12),
                      if (d.types.isNotEmpty) _pricesCard(context, d),
                      const SizedBox(height: 12),
                      ShareRow(
                        title: ev!.title,
                        url: ev.url.isNotEmpty
                            ? ev.url
                            : 'https://tazkaraegy.com/e/${ev.slug.isNotEmpty ? ev.slug : ev.id}',
                      ),
                      const SizedBox(height: 90),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomSheet: d == null
          ? null
          : Container(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 10 + MediaQuery.of(context).padding.bottom),
              decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
              child: FilledButton(
                onPressed: () {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => SeatsScreen(detail: d),
                  ));
                },
                child: Text(d.hasLayout ? 'اختار مقعدك' : 'اختار عدد التذاكر'),
              ),
            ),
    );
  }

  Widget _venueCard(BuildContext context, EvDetail d, Ev ev) {
    final c = context.c;
    return Container(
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
              Icon(Icons.place_outlined, size: 18, color: c.acc),
              const SizedBox(width: 6),
              Text('مكان الفعالية', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800, color: c.txt)),
            ],
          ),
          const SizedBox(height: 8),
          Text(ev.venue, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          if (ev.area.isNotEmpty)
            Text('${ev.area}، ${ev.city}', style: TextStyle(fontSize: 12.5, color: c.dim)),
          if (ev.address.isNotEmpty)
            Text(ev.address, style: TextStyle(fontSize: 12, color: c.dim2, height: 1.6)),
          if (_mapUrl(ev) != null) ...[
            const SizedBox(height: 10),
            MapEmbed(url: _mapUrl(ev)!),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: d.dirsUrl.isEmpty ? null : () => launchUrl(Uri.parse(d.dirsUrl), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.directions, size: 18),
                  label: const Text('الاتجاهات'),
                ),
              ),
              if (ev.lat != null && ev.lon != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse('https://www.google.com/maps/search/?api=1&query=${ev.lat},${ev.lon}'),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text('الخريطة'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _pricesCard(BuildContext context, EvDetail d) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('الفئات والأسعار', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800, color: c.txt)),
          const SizedBox(height: 8),
          for (final t in d.types)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(child: Text(t.name, style: const TextStyle(fontSize: 13.5))),
                  Text(money(t.price), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.acc)),
                ],
              ),
            ),
          if (d.hasLayout) ...[
            const SizedBox(height: 6),
            Text(
              '${d.seatsTotal - d.seatsSold} مقعد متاح من ${d.seatsTotal}',
              style: TextStyle(fontSize: 11.5, color: c.dim2),
            ),
          ],
        ],
      ),
    );
  }
}

/// نفس رابط الـ embed اللي الموقع بيستخدمه — من غير أي API key
String? _mapUrl(Ev ev) {
  if (ev.lat != null && ev.lon != null) {
    return 'https://maps.google.com/maps?q=${ev.lat},${ev.lon}&z=16&hl=ar&output=embed';
  }
  final a = [ev.address, ev.area, ev.city].where((x) => x.trim().isNotEmpty).join('، ');
  if (a.trim().isEmpty) return null;
  return 'https://maps.google.com/maps?q=${Uri.encodeComponent('$a، مصر')}&z=15&hl=ar&output=embed';
}
