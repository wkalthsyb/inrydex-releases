import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';

/// إنشاء/تعديل فعالية من التطبيق: البيانات الأساسية + أنواع التذاكر والأسعار
class OrgEventForm extends StatefulWidget {
  final int? id;
  const OrgEventForm({super.key, this.id});

  @override
  State<OrgEventForm> createState() => _OrgEventFormState();
}

class _TypeRow {
  int id;
  TextEditingController name;
  TextEditingController price;
  _TypeRow({this.id = 0, String n = '', String p = ''})
      : name = TextEditingController(text: n),
        price = TextEditingController(text: p);
}

class _OrgEventFormState extends State<OrgEventForm> {
  bool _loading = false;
  bool _busy = false;
  String? _error;
  String _status = '';
  String _mode = 'seated';
  DateTime _date = DateTime.now().add(const Duration(days: 7));
  TimeOfDay _time = const TimeOfDay(hour: 20, minute: 0);
  final _title = TextEditingController();
  final _cat = TextEditingController();
  final _venue = TextEditingController();
  final _city = TextEditingController(text: 'القاهرة');
  final _area = TextEditingController();
  final _address = TextEditingController();
  final _desc = TextEditingController();
  final List<_TypeRow> _types = [];

  bool get _isNew => widget.id == null;

  @override
  void initState() {
    super.initState();
    if (!_isNew) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await Api.instance.get('org/event/${widget.id}');
      final e = (r['event'] as Map).cast<String, dynamic>();
      setState(() {
        _title.text = (e['title'] ?? '').toString();
        _cat.text = (e['category'] ?? '').toString();
        _venue.text = (e['venue'] ?? '').toString();
        _city.text = (e['city'] ?? '').toString();
        _area.text = (e['area'] ?? '').toString();
        _address.text = (e['address'] ?? '').toString();
        _desc.text = (e['description'] ?? '').toString();
        _mode = (e['mode'] ?? 'seated').toString();
        _status = (e['status'] ?? '').toString();
        final d = (e['date'] ?? '').toString();
        if (d.length >= 10) {
          final p = d.split('-');
          _date = DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
        }
        final t = (e['time'] ?? '').toString();
        if (t.length >= 5) {
          final p = t.split(':');
          _time = TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
        }
        _types.clear();
        for (final x in (e['types'] as List? ?? [])) {
          final m = (x as Map).cast<String, dynamic>();
          _types.add(_TypeRow(id: (m['id'] ?? 0) as int, n: (m['name'] ?? '').toString(), p: (m['price'] ?? '').toString()));
        }
        if (_types.isEmpty) _types.add(_TypeRow(n: 'عادي'));
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String get _dateStr => '${_date.year.toString().padLeft(4, '0')}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}';
  String get _timeStr => '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

  Future<void> _save({bool publish = false}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final body = {
        'title': _title.text.trim(),
        'category': _cat.text.trim(),
        'venue': _venue.text.trim(),
        'city': _city.text.trim(),
        'area': _area.text.trim(),
        'address': _address.text.trim(),
        'description': _desc.text.trim(),
        'mode': _mode,
        'date': _dateStr,
        'time': _timeStr,
        'types': _types
            .where((t) => t.name.text.trim().isNotEmpty)
            .map((t) => {'id': t.id, 'name': t.name.text.trim(), 'price': double.tryParse(t.price.text.trim()) ?? 0})
            .toList(),
      };
      final r = await Api.instance.post(_isNew ? 'org/event' : 'org/event/${widget.id}', body);
      final evMap = (r['event'] as Map?)?.cast<String, dynamic>();
      final id = (evMap?['id'] as num?)?.toInt() ?? (r['id'] as num?)?.toInt();
      if (id == null) {
        throw Exception('مقدرناش نحفظ الفعالية — جرّب تاني');
      }
      if (publish) {
        await Api.instance.post('org/event/$id/publish', {});
      }
      if (mounted) Navigator.of(context).pop(true);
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
      appBar: AppBar(title: Text(_isNew ? 'فعالية جديدة' : 'تعديل الفعالية')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                if (_status.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(_status == 'published' ? 'منشورة' : 'مسودة (مش ظاهرة للجمهور)',
                        style: TextStyle(fontSize: 12, color: _status == 'published' ? c.ok : c.dim)),
                  ),
                TextField(controller: _title, decoration: const InputDecoration(labelText: 'اسم الفعالية')),
                const SizedBox(height: 10),
                TextField(controller: _cat, decoration: const InputDecoration(labelText: 'التصنيف (حفلة، مسرح، مؤتمر...)')),
                const SizedBox(height: 10),
                TextField(controller: _venue, decoration: const InputDecoration(labelText: 'المكان (اسم القاعة/المسرح)')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _city, decoration: const InputDecoration(labelText: 'المدينة'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: _area, decoration: const InputDecoration(labelText: 'المنطقة'))),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: _address, decoration: const InputDecoration(labelText: 'العنوان بالتفصيل')),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate: _date,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 730)),
                          );
                          if (d != null) setState(() => _date = d);
                        },
                        icon: const Icon(Icons.event, size: 18),
                        label: Text(_dateStr),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final t = await showTimePicker(context: context, initialTime: _time);
                          if (t != null) setState(() => _time = t);
                        },
                        icon: const Icon(Icons.schedule, size: 18),
                        label: Text(_timeStr),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('نوع التذاكر', style: TextStyle(fontWeight: FontWeight.w800, color: c.txt, fontSize: 13.5)),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'seated', label: Text('مقاعد مرقّمة')),
                    ButtonSegment(value: 'qty', label: Text('عدد تذاكر')),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) => setState(() => _mode = s.first),
                ),
                const SizedBox(height: 10),
                ..._types.asMap().entries.map((en) {
                  final i = en.key;
                  final t = en.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: t.name,
                            decoration: InputDecoration(labelText: 'النوع ${i + 1} (VIP / عادي)'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: t.price,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'السعر'),
                          ),
                        ),
                        IconButton(
                          onPressed: _types.length == 1 ? null : () => setState(() => _types.removeAt(i)),
                          icon: const Icon(Icons.delete_outline, size: 20),
                        ),
                      ],
                    ),
                  );
                }),
                TextButton.icon(
                  onPressed: () => setState(() => _types.add(_TypeRow())),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('نوع تذكرة تاني'),
                ),
                const SizedBox(height: 10),
                TextField(controller: _desc, maxLines: 3, decoration: const InputDecoration(labelText: 'وصف الفعالية')),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: TextStyle(color: c.bad, fontSize: 12.5)),
                ],
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _busy ? null : () => _save(),
                  child: _busy
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('حفظ'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _busy ? null : () => _save(publish: true),
                  child: const Text('حفظ ونشر'),
                ),
                if (!_isNew && _status != 'published') ...[
                  const SizedBox(height: 6),
                  Text(
                    'بعد الحفظ تقدر تبني خريطة المقاعد من لوحة التحكم على الكمبيوتر.',
                    style: TextStyle(fontSize: 11.5, color: c.dim2),
                  ),
                ],
              ],
            ),
    );
  }
}
