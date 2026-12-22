import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/models.dart';

/// تخزين التذاكر على الجهاز عشان تشتغل من غير نت (كل التذاكر مش آخر واحدة)
class LocalDb {
  static Database? _db;

  static Future<Database> _open() async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, 'tazkira.db'),
      version: 1,
      onCreate: (db, v) async {
        await db.execute('CREATE TABLE orders ('
            'code TEXT PRIMARY KEY, status TEXT, total REAL, qty INTEGER, '
            'created_at TEXT, paid_at TEXT, event_title TEXT, starts_at TEXT, '
            'venue TEXT, city TEXT, cover TEXT, json TEXT)');
        await db.execute('CREATE TABLE tickets ('
            'code TEXT PRIMARY KEY, order_code TEXT, seat TEXT, type TEXT, '
            'price REAL, status TEXT, event_title TEXT, starts_at TEXT, '
            'venue TEXT, city TEXT, address TEXT, dirs_url TEXT)');
      },
    );
    return _db!;
  }

  static Future<void> saveOrders(List<OrderItem> orders) async {
    final db = await _open();
    final batch = db.batch();
    batch.delete('orders');
    batch.delete('tickets');
    for (final o in orders) {
      batch.insert('orders', {
        'code': o.code,
        'status': o.status,
        'total': o.total,
        'qty': o.qty,
        'created_at': o.createdAt,
        'paid_at': o.paidAt,
        'event_title': o.event.title,
        'starts_at': o.event.startsAt,
        'venue': o.event.venue,
        'city': o.event.city,
        'cover': o.event.cover,
        'json': jsonEncode({
          'code': o.code,
          'status': o.status,
          'total': o.total,
          'qty': o.qty,
          'created_at': o.createdAt,
          'paid_at': o.paidAt,
          'event': o.event.toMap(),
          'tickets': o.tickets
              .map((t) => {
                    'code': t.code,
                    'seat': t.seat,
                    'type': t.type,
                    'price': t.price,
                    'status': t.status,
                    'verify_url': t.verifyUrl,
                  })
              .toList(),
        }),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      for (final t in o.tickets) {
        batch.insert('tickets', {
          'code': t.code,
          'order_code': o.code,
          'seat': t.seat,
          'type': t.type,
          'price': t.price,
          'status': t.status,
          'event_title': o.event.title,
          'starts_at': o.event.startsAt,
          'venue': o.event.venue,
          'city': o.event.city,
          'address': o.event.address,
          'dirs_url': o.event.dirsUrl,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
    await batch.commit(noResult: true);
  }

  static Future<List<OrderItem>> orders() async {
    final db = await _open();
    final rows = await db.query('orders', orderBy: 'starts_at ASC');
    return rows
        .map((r) => OrderItem.fromJson(
              jsonDecode(r['json'] as String) as Map<String, dynamic>,
            ))
        .toList();
  }

  static Future<Map<String, dynamic>?> ticket(String code) async {
    final db = await _open();
    final rows = await db.query('tickets', where: 'code = ?', whereArgs: [code], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }
}
