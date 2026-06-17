import 'dart:convert';
import 'package:sqflite/sqflite.dart';

class EventRow {
  final int id;
  final int profileId;
  final int? symbolId;
  final String eventType;
  final Map<String, dynamic> eventData;
  final String sessionId;
  final DateTime timestamp;

  const EventRow({
    required this.id,
    required this.profileId,
    this.symbolId,
    required this.eventType,
    required this.eventData,
    required this.sessionId,
    required this.timestamp,
  });

  factory EventRow.fromMap(Map<String, dynamic> m) => EventRow(
        id: m['id'] as int,
        profileId: m['profile_id'] as int,
        symbolId: m['symbol_id'] as int?,
        eventType: m['event_type'] as String,
        eventData: jsonDecode(m['event_data'] as String? ?? '{}')
            as Map<String, dynamic>,
        sessionId: m['session_id'] as String,
        timestamp: DateTime.fromMillisecondsSinceEpoch(m['timestamp'] as int),
      );

  Map<String, dynamic> toMap() => {
        'profile_id': profileId,
        'symbol_id': symbolId,
        'event_type': eventType,
        'event_data': jsonEncode(eventData),
        'session_id': sessionId,
        'timestamp': timestamp.millisecondsSinceEpoch,
      };
}

abstract final class EventTypes {
  static const symbolTap = 'symbol_tap';
  static const phraseSpeech = 'phrase_speech';
  static const boardNavigate = 'board_navigate';
  static const profileSwitch = 'profile_switch';
  static const sessionStart = 'session_start';
  static const sessionEnd = 'session_end';
}

class EventsDao {
  late Database db;

  EventsDao(this.db);

  Future<void> insert(EventRow row) async {
    await db.insert('usage_events', row.toMap());
  }

  Future<List<EventRow>> getByProfile(
    int profileId, {
    DateTime? from,
    DateTime? to,
    String? eventType,
    int limit = 500,
  }) async {
    final conditions = ['profile_id = ?'];
    final args = <dynamic>[profileId];

    if (from != null) {
      conditions.add('timestamp >= ?');
      args.add(from.millisecondsSinceEpoch);
    }
    if (to != null) {
      conditions.add('timestamp <= ?');
      args.add(to.millisecondsSinceEpoch);
    }
    if (eventType != null) {
      conditions.add('event_type = ?');
      args.add(eventType);
    }

    final rows = await db.query(
      'usage_events',
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'timestamp DESC',
      limit: limit,
    );
    return rows.map(EventRow.fromMap).toList();
  }

  Future<Map<String, int>> getSymbolFrequency(
    int profileId, {
    DateTime? from,
    DateTime? to,
  }) async {
    final conditions = [
      'ue.profile_id = ?',
      "ue.event_type = '${EventTypes.symbolTap}'",
      's.label IS NOT NULL',
    ];
    final args = <dynamic>[profileId];

    if (from != null) {
      conditions.add('ue.timestamp >= ?');
      args.add(from.millisecondsSinceEpoch);
    }
    if (to != null) {
      conditions.add('ue.timestamp <= ?');
      args.add(to.millisecondsSinceEpoch);
    }

    final rows = await db.rawQuery(
      '''
      SELECT s.label, COUNT(*) as cnt
      FROM usage_events ue
      LEFT JOIN symbols s ON ue.symbol_id = s.id
      WHERE ${conditions.join(' AND ')}
      GROUP BY s.label
      ORDER BY cnt DESC
      LIMIT 100
      ''',
      args,
    );

    return {
      for (final r in rows) r['label'] as String: r['cnt'] as int,
    };
  }

  Future<void> pruneBefore(DateTime cutoff) async {
    await db.delete(
      'usage_events',
      where: 'timestamp < ?',
      whereArgs: [cutoff.millisecondsSinceEpoch],
    );
  }
}
