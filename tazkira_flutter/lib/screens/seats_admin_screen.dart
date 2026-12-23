import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/theme.dart';
import '../widgets/seat_map.dart';

/// حجب وفتح كراسي الفعالية من التطبيق
class SeatsAdminScreen extends StatefulWidget {
  const SeatsAdminScreen({super.key});

  @override
  State<SeatsAdminScreen> createState() => _SeatsAdminScreenState();
}

class _SeatsAdminScreenState extends State<SeatsAdminScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _eventId;
  List<Map<String, dynamic>> _events = [];
  List<SeatSection> _sections = [];
  final _ctrl = SeatMapController();

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    try {
      final r = await Api.instance.get('org/events');
      final list = ((r['events'] as List?) ?? [])
          .map((e) => (e as Map).cast<String, dynamic>())
          .toList();
      setState(() {
        _events = list;
        _loading = false;
      });
      if (list.length == 1) {
        _eventId = list.first['id'].toString();
        await _loadSeats();
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadSeats() async {
    if (_eventId == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Api.instance.get('org/event/$_eventId/seats');
      final secs = ((r['sections'] as List?) ?? [])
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

  Future<void> _tapSeat(SeatHit hit) async {
    if (_busy) return;
    if (hit.status == 's' || hit.status == 'r') {
      _snack('الكرسي مبيع أو محجوز — مش ممكن تغييره');
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await Api.instance.post('org/event/$_eventId/seats/toggle', {'seat_id': hit.id});
      final st = (r['status'] ?? '').toString();
      _snack(st == 'blocked' ? 'الكرسي اتحجب' : 'الكرسي رجع متاح');
      await _loadSeats();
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

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      appBar: AppBar(
        title: const Text('حجب الكراسي'),
        actions: [
          IconButton(onPressed: _sections.isEmpty ? null : _loadSeats, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          if (_events.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: DropdownButtonFormField<String>(
                value: _eventId,
                decoration: const InputDecoration(labelText: 'الفعالية'),
                items: _events
                    .map((e) => DropdownMenuItem<String>(
                          value: e['id'].toString(),
                          child: Text((e['title'] ?? '').toString(), overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) {
                  setState(() => _eventId = v);
                  _loadSeats();
                },
              ),
            ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                _legend(c, 'متاح', c.ok),
                const SizedBox(width: 12),
                _legend(c, 'محجوب', c.bad),
                const SizedBox(width: 12),
                _legend(c, 'مبيع', c.dim),
                const Spacer(),
                if (_busy) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : (_error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: c.bad)),
                        ),
                      )
                    : (_sections.isEmpty
                        ? Center(
                            child: Text('اختار فعالية عندها كراسي',
                                style: TextStyle(color: c.dim, fontSize: 13)),
                          )
                        : SeatMap(
                            sections: _sections,
                            selected: const <int>{},
                            onTapSeat: _tapSeat,
                            controller: _ctrl,
                          ))),
          ),
        ],
      ),
    );
  }

  Widget _legend(AppColors c, String label, Color tone) => Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: tone, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(color: c.dim, fontSize: 11.5)),
        ],
      );
}
