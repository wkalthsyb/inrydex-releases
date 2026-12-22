import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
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
      body: SafeArea(
        child: IndexedStack(
          index: idx,
          children: tabs,
        ),
      ),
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
  List<Map<String, dynamic>> _cats = [];
  String _cat = '';
  bool _loading = true;
  String? _error;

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
      final res = await Api.instance.get('events', query: {
        if (_search.text.trim().isNotEmpty) 'q': _search.text.trim(),
        if (_cat.isNotEmpty) 'cat': _cat,
      });
      setState(() {
        _events = ((res['events'] as List?) ?? [])
            .map((e) => Ev.fromJson((e as Map).cast<String, dynamic>()))
            .toList();
        _cats = ((res['categories'] as List?) ?? []).map((e) => (e as Map).cast<String, dynamic>()).toList();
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
                  Text('الفعاليات', style: Theme.of(context).textTheme.titleLarge),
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
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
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
                    _chip(
                      '${cat['name']}',
                      _cat == cat['name'],
                      () {
                        setState(() => _cat = '${cat['name']}');
                        _load();
                      },
                    ),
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
            SliverFillRemaining(
              hasScrollBody: false,
              child: _errorBox(_error!),
            )
          else if (_events.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.event_busy_outlined, size: 46, color: c.dim2),
                    const SizedBox(height: 10),
                    Text('مفيش فعاليات متاحة دلوقتي', style: TextStyle(color: c.dim)),
                  ],
                ),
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
          const SliverToBoxAdapter(child: SizedBox(height: 18)),
        ],
      ),
    );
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
            SizedBox(
              width: 160,
              child: FilledButton(onPressed: _load, child: const Text('حاول تاني')),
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
                          'من ${money(ev.minPrice!)}',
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
