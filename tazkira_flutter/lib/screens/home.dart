import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import 'event_screen.dart';
import 'tickets_screen.dart';
import 'account_screen.dart';
import 'org_screen.dart';
import '../core/session.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final ThemeMode themeMode;
  const HomeScreen({super.key, required this.onToggleTheme, required this.themeMode});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ValueListenableBuilder<int>(
      valueListenable: Session.rev,
      builder: (context, _, __) {
        final isOrg = Session.instance.isOrg;
        final tabs = <Widget>[
          _EventsTab(onToggleTheme: widget.onToggleTheme, themeMode: widget.themeMode),
          if (isOrg) const OrgScreen() else const TicketsScreen(),
          const AccountScreen(),
        ];
        final idx = _tab < tabs.length ? _tab : 0;
        return Scaffold(
          body: SafeArea(child: IndexedStack(index: idx, children: tabs)),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: c.card,
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: BottomNavigationBar(
              currentIndex: idx,
              onTap: (i) => setState(() => _tab = i),
              backgroundColor: Colors.transparent,
              elevation: 0,
              selectedItemColor: c.acc,
              unselectedItemColor: c.dim2,
              type: BottomNavigationBarType.fixed,
              selectedLabelStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 11.5, fontWeight: FontWeight.w700),
              unselectedLabelStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 11.5),
              items: [
                const BottomNavigationBarItem(icon: Icon(Icons.local_activity_outlined), activeIcon: Icon(Icons.local_activity), label: 'الفعاليات'),
                if (isOrg)
                  const BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), activeIcon: Icon(Icons.dashboard), label: 'لوحتي')
                else
                  const BottomNavigationBarItem(icon: Icon(Icons.confirmation_number_outlined), activeIcon: Icon(Icons.confirmation_number), label: 'تذاكري'),
                const BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'حسابي'),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// أقسام الاكتشاف في الرئيسية
class _Section {
  final String key;
  final String title;
  final List<Ev> events;
  _Section(this.key, this.title, this.events);
}

class _EventsTab extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final ThemeMode themeMode;
  const _EventsTab({required this.onToggleTheme, required this.themeMode});

  @override
  State<_EventsTab> createState() => _EventsTabState();
}

class _EventsTabState extends State<_EventsTab> {
  final _search = TextEditingController();
  List<Ev> _events = [];
  List<_Section> _sections = [];
  List<Map<String, dynamic>> _cats = [];
  List<String> _cities = [];

  String _cat = '';
  String _kind = '';
  String _sort = 'soon';
  String _city = '';
  String _from = '';
  String _to = '';
  String _whenLabel = 'أي وقت';
  double? _lat;
  double? _lng;
  bool _near = false;

  bool _loading = true;
  String? _error;
  String? _nearNote;

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<String> get _interests {
    final raw = _prefsCache ?? '';
    return raw.isEmpty ? <String>[] : raw.split(',').where((s) => s.trim().isNotEmpty).toList();
  }

  String? _prefsCache;

  Future<void> _loadInterests() async {
    final p = await SharedPreferences.getInstance();
    _prefsCache = p.getString('interests') ?? '';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _loadInterests();
      final res = await Api.instance.get('discover', query: {
        if (_search.text.trim().isNotEmpty) 'q': _search.text.trim(),
        if (_cat.isNotEmpty) 'cat': _cat,
        if (_kind.isNotEmpty) 'kind': _kind,
        if (_sort.isNotEmpty) 'sort': _sort,
        if (_city.isNotEmpty) 'city': _city,
        if (_from.isNotEmpty) 'from': _from,
        if (_to.isNotEmpty) 'to': _to,
        if (_near && _lat != null && _lng != null) 'lat': '$_lat',
        if (_near && _lat != null && _lng != null) 'lng': '$_lng',
        if (_interests.isNotEmpty) 'interests': _interests.join(','),
      });
      final secs = <_Section>[];
      for (final s in ((res['sections'] as List?) ?? [])) {
        final m = (s as Map).cast<String, dynamic>();
        secs.add(_Section(
          '${m['key']}',
          '${m['title']}',
          ((m['events'] as List?) ?? []).map((e) => Ev.fromJson((e as Map).cast<String, dynamic>())).toList(),
        ));
      }
      setState(() {
        _events = ((res['events'] as List?) ?? []).map((e) => Ev.fromJson((e as Map).cast<String, dynamic>())).toList();
        _sections = secs;
        _cats = ((res['categories'] as List?) ?? []).map((e) => (e as Map).cast<String, dynamic>()).toList();
        _cities = ((res['cities'] as List?) ?? []).map((e) => '$e').toList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _useMyLocation() async {
    setState(() => _nearNote = null);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        setState(() {
          _near = false;
          _sort = 'soon';
          _nearNote = 'مش مسموح بالموقع — اختار مدينتك من الفلتر وهنعرضلك الأقرب ليك.';
        });
        _load();
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 12)),
      );
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _near = true;
        _sort = 'near';
      });
      await _load();
    } catch (_) {
      setState(() {
        _near = false;
        _sort = 'soon';
        _nearNote = 'مش قادرين نوصل لموقعك دلوقتي — اختار مدينتك من الفلتر.';
      });
      _load();
    }
  }

  void _resetFilters() {
    setState(() {
      _cat = '';
      _kind = '';
      _sort = 'soon';
      _city = '';
      _from = '';
      _to = '';
      _whenLabel = 'أي وقت';
      _near = false;
      _lat = null;
      _lng = null;
      _search.clear();
      _nearNote = null;
    });
    _load();
  }

  bool get _anyFilter =>
      _cat.isNotEmpty || _kind.isNotEmpty || _city.isNotEmpty || _from.isNotEmpty || _near || _search.text.trim().isNotEmpty;

  Future<void> _openFilters() async {
    final c = context.c;
    await showModalBottomSheet(
      context: context,
      backgroundColor: c.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) {
        String city = _city;
        String when = _whenLabel;
        return StatefulBuilder(builder: (ctx, setLocal) {
          final now = DateTime.now();
          final presets = <String, List<String>>{
            'أي وقت': ['', ''],
            'النهارده': [_d(now), _d(now)],
            'بكرة': [_d(now.add(const Duration(days: 1))), _d(now.add(const Duration(days: 1)))],
            'الأسبوع ده': [_d(now), _d(now.add(const Duration(days: 7)))],
            'الشهر ده': [_d(now), _d(now.add(const Duration(days: 30)))],
          };
          return Padding(
            padding: EdgeInsets.fromLTRB(18, 16, 18, 18 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('بحث متقدم', style: TextStyle(fontFamily: 'Cairo', fontSize: 17, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, size: 20)),
                ]),
                const SizedBox(height: 6),
                Text('المدينة', style: TextStyle(color: c.dim, fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _pill('كل المدن', city.isEmpty, () => setLocal(() => city = '')),
                  for (final ct in _cities)
                    _pill(ct, city == ct, () => setLocal(() => city = ct)),
                ]),
                const SizedBox(height: 16),
                Text('التاريخ', style: TextStyle(color: c.dim, fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final p in presets.keys)
                    _pill(p, when == p, () => setLocal(() => when = p)),
                ]),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _city = '';
                          _from = '';
                          _to = '';
                          _whenLabel = 'أي وقت';
                        });
                        Navigator.pop(ctx);
                        _load();
                      },
                      child: const Text('مسح'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        final w = presets[when] ?? ['', ''];
                        setState(() {
                          _city = city;
                          _from = w[0];
                          _to = w[1];
                          _whenLabel = when;
                        });
                        Navigator.pop(ctx);
                        _load();
                      },
                      child: const Text('تطبيق'),
                    ),
                  ),
                ]),
              ],
            ),
          );
        });
      },
    );
  }

  static String _d(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Widget _pill(String label, bool on, VoidCallback tap) {
    final c = context.c;
    return GestureDetector(
      onTap: tap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: on ? c.acc.withOpacity(0.16) : c.card2,
          border: Border.all(color: on ? c.acc : c.line),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: TextStyle(fontFamily: 'Cairo', fontSize: 12.5, fontWeight: on ? FontWeight.w700 : FontWeight.w400, color: on ? c.acc : c.dim)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return RefreshIndicator(
      color: c.acc,
      onRefresh: _load,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  Text('اكتشف فعالياتك', style: Theme.of(context).textTheme.titleLarge),
                  const Spacer(),
                  IconButton(
                    onPressed: widget.onToggleTheme,
                    icon: Icon(
                      widget.themeMode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                      color: c.dim,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Text('حفلات، مسرحيات، مؤتمرات ومعارض — قريب منك وفي كل مصر.',
                  style: TextStyle(color: c.dim, fontSize: 12.5)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _load(),
                      decoration: InputDecoration(
                        hintText: 'دوّر على فعالية أو مكان…',
                        prefixIcon: Icon(Icons.search, color: c.dim2, size: 20),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                icon: Icon(Icons.close, size: 18, color: c.dim2),
                                onPressed: () {
                                  _search.clear();
                                  _load();
                                },
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _openFilters,
                    child: Container(
                      height: 48,
                      width: 48,
                      decoration: BoxDecoration(
                        color: (_city.isNotEmpty || _from.isNotEmpty) ? c.acc.withOpacity(0.16) : c.card,
                        border: Border.all(color: (_city.isNotEmpty || _from.isNotEmpty) ? c.acc : c.line),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.tune_rounded, color: (_city.isNotEmpty || _from.isNotEmpty) ? c.acc : c.dim, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _useMyLocation,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
                        decoration: BoxDecoration(
                          color: _near ? c.acc.withOpacity(0.16) : c.card,
                          border: Border.all(color: _near ? c.acc : c.line),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.near_me_outlined, size: 18, color: _near ? c.acc : c.dim),
                            const SizedBox(width: 6),
                            Text(_near ? 'قريب مني ✕' : 'قريب منك',
                                style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _near ? c.acc : c.dim)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_anyFilter)
                    GestureDetector(
                      onTap: _resetFilters,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
                        decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line), borderRadius: BorderRadius.circular(14)),
                        child: Text('مسح الفلاتر', style: TextStyle(fontFamily: 'Cairo', fontSize: 12.5, color: c.dim)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_nearNote != null)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: c.card2,
                  border: Border.all(color: c.line),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_nearNote!, style: TextStyle(color: c.dim, fontSize: 12)),
              ),
            ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _chip('الكل', _cat.isEmpty, () {
                    setState(() => _cat = '');
                    _load();
                  }),
                  for (final cat in _cats)
                    _chip('${cat['name']} (${cat['count']})', _cat == cat['name'], () {
                      setState(() => _cat = '${cat['name']}');
                      _load();
                    }),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                children: [
                  _seg('الكل', _kind.isEmpty, () {
                    setState(() => _kind = '');
                    _load();
                  }),
                  _seg('مجاني', _kind == 'free', () {
                    setState(() => _kind = 'free');
                    _load();
                  }),
                  _seg('مدفوع', _kind == 'paid', () {
                    setState(() => _kind = 'paid');
                    _load();
                  }),
                  const SizedBox(width: 14),
                  _seg('الأقرب', _sort == 'soon' || _sort == 'near', () {
                    setState(() => _sort = _near ? 'near' : 'soon');
                    _load();
                  }),
                  _seg('الأكثر حجزاً', _sort == 'trending', () {
                    setState(() => _sort = 'trending');
                    _load();
                  }),
                  _seg('الأكثر مشاهدة', _sort == 'viewed', () {
                    setState(() => _sort = 'viewed');
                    _load();
                  }),
                ],
              ),
            ),
          ),
          if (_loading)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator(color: c.acc)),
            )
          else if (_error != null)
            SliverFillRemaining(hasScrollBody: false, child: _errorBox(_error!))
          else ...[
            for (final s in _sections)
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Row(children: [
                        Text(s.title, style: const TextStyle(fontFamily: 'Cairo', fontSize: 16.5, fontWeight: FontWeight.w800)),
                        const Spacer(),
                        if (s.key == 'trending')
                          GestureDetector(
                            onTap: () {
                              setState(() => _sort = 'trending');
                              _load();
                            },
                            child: Text('شوف الكل', style: TextStyle(color: c.acc, fontSize: 12.5, fontWeight: FontWeight.w700)),
                          ),
                        if (s.key == 'viewed')
                          GestureDetector(
                            onTap: () {
                              setState(() => _sort = 'viewed');
                              _load();
                            },
                            child: Text('شوف الكل', style: TextStyle(color: c.acc, fontSize: 12.5, fontWeight: FontWeight.w700)),
                          ),
                      ]),
                    ),
                    SizedBox(
                      height: 218,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: s.events.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (ctx, i) => SizedBox(width: 190, child: _DiscCard(ev: s.events[i], meta: _metaFor(s.key, s.events[i]))),
                      ),
                    ),
                  ],
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                child: Row(children: [
                  Text(_near ? 'فعاليات قريبة منك' : (_anyFilter ? 'نتايج البحث' : 'كل الفعاليات'),
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 16.5, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  Text('${_events.length} فعالية', style: TextStyle(color: c.dim2, fontSize: 12)),
                ]),
              ),
            ),
            if (_events.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 50),
                  child: Column(children: [
                    Icon(Icons.event_busy_outlined, size: 46, color: c.dim2),
                    const SizedBox(height: 10),
                    Text('مفيش فعاليات مطابقة', style: TextStyle(color: c.dim)),
                    const SizedBox(height: 8),
                    TextButton(onPressed: _resetFilters, child: const Text('شوف كل الفعاليات')),
                  ]),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                    child: _EventCard(ev: _events[i]),
                  ),
                  childCount: _events.length,
                ),
              ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 18)),
        ],
      ),
    );
  }

  String? _metaFor(String key, Ev e) {
    if (key == 'trending') return 'الأكثر حجزاً';
    if (key == 'viewed') return 'الأكثر مشاهدة';
    return null;
  }

  Widget _chip(String label, bool on, VoidCallback tap) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: GestureDetector(
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: on ? c.acc.withOpacity(0.14) : c.card,
            border: Border.all(color: on ? c.acc : c.line),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12.5,
              fontWeight: on ? FontWeight.w700 : FontWeight.w400,
              color: on ? c.acc : c.dim,
            ),
          ),
        ),
      ),
    );
  }

  Widget _seg(String label, bool on, VoidCallback tap) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: GestureDetector(
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: on ? c.acc : c.card,
            border: Border.all(color: on ? c.acc : c.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(label,
              style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: on ? const Color(0xFF151009) : c.dim)),
        ),
      ),
    );
  }

  Widget _errorBox(String msg) {
    final c = context.c;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off_rounded, size: 44, color: c.dim2),
            const SizedBox(height: 12),
            Text(msg, textAlign: TextAlign.center, style: TextStyle(color: c.dim, fontSize: 13)),
            const SizedBox(height: 14),
            SizedBox(width: 160, child: FilledButton(onPressed: _load, child: const Text('حاول تاني'))),
          ],
        ),
      ),
    );
  }
}

/// كارت صغير للأقسام الأفقية
class _DiscCard extends StatelessWidget {
  final Ev ev;
  final String? meta;
  const _DiscCard({required this.ev, this.meta});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final free = ev.minPrice != null && ev.minPrice == 0;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => EventScreen(eventId: ev.id, preview: ev))),
      child: Container(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 120,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ev.cover.isEmpty
                      ? Container(color: c.card2)
                      : CachedNetworkImage(
                          imageUrl: ev.cover,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(color: c.card2),
                          errorWidget: (_, __, ___) => Container(color: c.card2),
                        ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.black.withOpacity(0.55), borderRadius: BorderRadius.circular(20)),
                      child: Text(ev.category, style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                  ),
                  if (free)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: c.ok, borderRadius: BorderRadius.circular(20)),
                        child: const Text('مجاني', style: TextStyle(fontSize: 10, color: Colors.black, fontWeight: FontWeight.w800)),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ev.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'Cairo', fontSize: 13.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(ev.city.isEmpty ? ev.venueLine : ev.city,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: c.dim2)),
                  const SizedBox(height: 4),
                  Row(children: [
                    Text(ev.startsAtAr.split('·').first.trim(), style: TextStyle(fontSize: 11, color: c.dim)),
                    const Spacer(),
                    Text(
                      ev.minPrice == null ? 'قريبًا' : (free ? 'مجاني' : 'من ${money(ev.minPrice!)}'),
                      style: TextStyle(fontFamily: 'Cairo', fontSize: 12, fontWeight: FontWeight.w800, color: c.acc),
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final Ev ev;
  const _EventCard({required this.ev});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => EventScreen(eventId: ev.id, preview: ev)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ev.cover.isEmpty
                  ? Container(color: c.card2)
                  : CachedNetworkImage(
                      imageUrl: ev.cover,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: c.card2),
                      errorWidget: (_, __, ___) => Container(color: c.card2),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ev.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'Cairo', fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (ev.minPrice != null)
                        Text(
                          ev.minPrice == 0 ? 'مجاني' : 'من ${money(ev.minPrice!)}',
                          style: TextStyle(fontFamily: 'Cairo', fontSize: 12.5, fontWeight: FontWeight.w700, color: c.acc),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(ev.startsAtAr, style: TextStyle(fontSize: 12.5, color: c.dim)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.place_outlined, size: 14, color: c.dim2),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          ev.venueLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: c.dim2),
                        ),
                      ),
                    ],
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
