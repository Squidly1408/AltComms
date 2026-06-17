import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';
import '../utils/logger.dart';
import 'daos/boards_dao.dart';
import 'daos/events_dao.dart';
import 'daos/goals_dao.dart';
import 'daos/profiles_dao.dart';
import 'daos/quick_phrases_dao.dart';
import 'daos/symbols_dao.dart';

export 'daos/boards_dao.dart';
export 'daos/events_dao.dart';
export 'daos/goals_dao.dart';
export 'daos/profiles_dao.dart';
export 'daos/quick_phrases_dao.dart';
export 'daos/symbols_dao.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  late final ProfilesDao profiles = ProfilesDao(_db!);
  late final BoardsDao boards = BoardsDao(_db!);
  late final SymbolsDao symbols = SymbolsDao(_db!);
  late final EventsDao events = EventsDao(_db!);
  late final QuickPhrasesDao quickPhrases = QuickPhrasesDao(_db!);
  late final GoalsDao goals = GoalsDao(_db!);

  Future<void> init() async {
    if (_db != null) return;

    final dbPath = kIsWeb
        ? kDbName
        : p.join((await getApplicationDocumentsDirectory()).path, kDbName);

    _db = await openDatabase(
      dbPath,
      version: kDbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    );

    AppLogger.info('Database opened at $dbPath (v$kDbVersion)');

    // Re-assign DAOs after DB is ready
    _reassignDaos();
  }

  void _reassignDaos() {
    profiles.db = _db!;
    boards.db = _db!;
    symbols.db = _db!;
    events.db = _db!;
    quickPhrases.db = _db!;
    goals.db = _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    batch.execute('''
      CREATE TABLE profiles (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid          TEXT    NOT NULL UNIQUE,
        name          TEXT    NOT NULL,
        type          TEXT    NOT NULL DEFAULT 'child',
        language      TEXT    NOT NULL DEFAULT 'en',
        voice_id      TEXT,
        avatar_path   TEXT,
        color_scheme  INTEGER NOT NULL DEFAULT 0,
        font_scale    REAL    NOT NULL DEFAULT 1.0,
        access_method TEXT    NOT NULL DEFAULT 'touch',
        is_active     INTEGER NOT NULL DEFAULT 0,
        settings_json TEXT    NOT NULL DEFAULT '{}',
        created_at    INTEGER NOT NULL,
        updated_at    INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE boards (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid             TEXT    NOT NULL UNIQUE,
        profile_id       INTEGER NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
        name             TEXT    NOT NULL,
        description      TEXT    NOT NULL DEFAULT '',
        icon_path        TEXT,
        columns          INTEGER NOT NULL DEFAULT 4,
        rows             INTEGER NOT NULL DEFAULT 4,
        type             TEXT    NOT NULL DEFAULT 'static',
        parent_board_id  INTEGER REFERENCES boards(id) ON DELETE SET NULL,
        background_color TEXT    NOT NULL DEFAULT '#F5F5F5',
        is_home          INTEGER NOT NULL DEFAULT 0,
        is_system        INTEGER NOT NULL DEFAULT 0,
        sort_order       INTEGER NOT NULL DEFAULT 0,
        created_at       INTEGER NOT NULL,
        updated_at       INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE symbols (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid             TEXT    NOT NULL UNIQUE,
        board_id         INTEGER NOT NULL REFERENCES boards(id) ON DELETE CASCADE,
        label            TEXT    NOT NULL,
        image_path       TEXT,
        image_url        TEXT,
        voice_text       TEXT,
        voice_id         TEXT,
        background_color TEXT    NOT NULL DEFAULT '#1565C0',
        text_color       TEXT    NOT NULL DEFAULT '#FFFFFF',
        border_color     TEXT,
        action           TEXT    NOT NULL DEFAULT 'speak',
        target_board_id  INTEGER REFERENCES boards(id) ON DELETE SET NULL,
        script_action    TEXT,
        grid_row         INTEGER NOT NULL DEFAULT 0,
        grid_col         INTEGER NOT NULL DEFAULT 0,
        row_span         INTEGER NOT NULL DEFAULT 1,
        col_span         INTEGER NOT NULL DEFAULT 1,
        is_visible       INTEGER NOT NULL DEFAULT 1,
        usage_count      INTEGER NOT NULL DEFAULT 0,
        sort_order       INTEGER NOT NULL DEFAULT 0,
        created_at       INTEGER NOT NULL,
        updated_at       INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE quick_phrases (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid             TEXT    NOT NULL UNIQUE,
        profile_id       INTEGER NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
        text             TEXT    NOT NULL,
        category         TEXT    NOT NULL DEFAULT 'general',
        sort_order       INTEGER NOT NULL DEFAULT 0,
        usage_count      INTEGER NOT NULL DEFAULT 0,
        background_color TEXT,
        is_emergency     INTEGER NOT NULL DEFAULT 0,
        created_at       INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE usage_events (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id  INTEGER NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
        symbol_id   INTEGER,
        event_type  TEXT    NOT NULL,
        event_data  TEXT    NOT NULL DEFAULT '{}',
        session_id  TEXT    NOT NULL,
        timestamp   INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE visual_schedules (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid           TEXT    NOT NULL UNIQUE,
        profile_id     INTEGER NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
        name           TEXT    NOT NULL,
        items_json     TEXT    NOT NULL DEFAULT '[]',
        scheduled_for  INTEGER,
        is_repeating   INTEGER NOT NULL DEFAULT 0,
        repeat_days    TEXT    NOT NULL DEFAULT '[]',
        created_at     INTEGER NOT NULL,
        updated_at     INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE goals (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id  INTEGER NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
        title       TEXT    NOT NULL,
        description TEXT    NOT NULL DEFAULT '',
        target      INTEGER NOT NULL DEFAULT 10,
        current     INTEGER NOT NULL DEFAULT 0,
        due_date    INTEGER,
        is_done     INTEGER NOT NULL DEFAULT 0,
        created_at  INTEGER NOT NULL,
        updated_at  INTEGER NOT NULL
      )
    ''');

    // Indexes for common queries
    batch.execute('CREATE INDEX idx_boards_profile ON boards(profile_id)');
    batch.execute('CREATE INDEX idx_boards_parent ON boards(parent_board_id)');
    batch.execute('CREATE INDEX idx_symbols_board ON symbols(board_id)');
    batch.execute('CREATE INDEX idx_symbols_grid ON symbols(board_id, grid_row, grid_col)');
    batch.execute('CREATE INDEX idx_events_profile_time ON usage_events(profile_id, timestamp)');
    batch.execute('CREATE INDEX idx_phrases_profile ON quick_phrases(profile_id, sort_order)');
    batch.execute('CREATE INDEX idx_goals_profile ON goals(profile_id)');

    await batch.commit(noResult: true);
    AppLogger.info('Database schema v2 created.');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    AppLogger.info('DB upgrade: v$oldVersion → v$newVersion');
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS goals (
          id          INTEGER PRIMARY KEY AUTOINCREMENT,
          profile_id  INTEGER NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
          title       TEXT    NOT NULL,
          description TEXT    NOT NULL DEFAULT '',
          target      INTEGER NOT NULL DEFAULT 10,
          current     INTEGER NOT NULL DEFAULT 0,
          due_date    INTEGER,
          is_done     INTEGER NOT NULL DEFAULT 0,
          created_at  INTEGER NOT NULL,
          updated_at  INTEGER NOT NULL
        )
      ''');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_goals_profile ON goals(profile_id)');
    }
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<void> deleteAll() async {
    if (_db == null) return;
    await _db!.transaction((txn) async {
      for (final table in [
        'goals',
        'usage_events',
        'quick_phrases',
        'symbols',
        'boards',
        'visual_schedules',
        'profiles',
      ]) {
        await txn.execute('DELETE FROM $table');
      }
    });
  }
}
