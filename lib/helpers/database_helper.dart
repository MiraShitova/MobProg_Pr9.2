import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/journal_entry.dart';
import '../models/tag.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'journal.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE journal_entries(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        mood TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        word_count INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE tags(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        color TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE entry_tags(
        entry_id INTEGER NOT NULL,
        tag_id INTEGER NOT NULL,
        PRIMARY KEY (entry_id, tag_id),
        FOREIGN KEY (entry_id) REFERENCES journal_entries(id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id) REFERENCES tags(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX idx_entries_created_at ON journal_entries(created_at)');
    await db.execute('CREATE INDEX idx_entries_mood ON journal_entries(mood)');
    await db.execute('CREATE INDEX idx_tags_name ON tags(name)');
  }

  // Entry CRUD
  Future<int> insertEntry(JournalEntry entry) async {
    final db = await database;
    int entryId = -1;
    await db.transaction((txn) async {
      entryId = await txn.insert('journal_entries', entry.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
      for (Tag tag in entry.tags) {
        int tagId = await _getOrInsertTagId(tag, txn);
        await txn.insert('entry_tags', {'entry_id': entryId, 'tag_id': tagId});
      }
    });
    return entryId;
  }

  Future<List<JournalEntry>> getEntries({String? mood, int? tagId, String? query}) async {
    final db = await database;
    String whereClause = '';
    List<dynamic> whereArgs = [];

    String searchQuery = '';
    if (query != null && query.isNotEmpty) {
      searchQuery = '(title LIKE ? OR content LIKE ?)';
      whereArgs.addAll(['%$query%', '%$query%']);
    }

    String moodQuery = '';
    if (mood != null) {
      moodQuery = 'mood = ?';
      whereArgs.add(mood);
    }

    String tagQuery = '';
    if (tagId != null) {
      tagQuery = 'id IN (SELECT entry_id FROM entry_tags WHERE tag_id = ?)';
      whereArgs.add(tagId);
    }

    List<String> conditions = [searchQuery, moodQuery, tagQuery].where((c) => c.isNotEmpty).toList();
    if (conditions.isNotEmpty) {
      // CORRECTED LINE: Removed the extra "WHERE"
      whereClause = conditions.join(' AND ');
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'journal_entries',
      where: whereClause.isNotEmpty ? whereClause : null,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'created_at DESC',
    );

    List<JournalEntry> entries = [];
    for (var map in maps) {
      JournalEntry entry = JournalEntry.fromMap(map);
      entry.tags = await getTagsForEntry(entry.id!);
      entries.add(entry);
    }
    return entries;
  }


  Future<int> updateEntry(JournalEntry entry) async {
    final db = await database;
    int entryId = -1;
    await db.transaction((txn) async {
        entryId = await txn.update('journal_entries', entry.toMap(),
            where: 'id = ?', whereArgs: [entry.id]);
        
        await txn.delete('entry_tags', where: 'entry_id = ?', whereArgs: [entry.id]);

        for (Tag tag in entry.tags) {
            int tagId = await _getOrInsertTagId(tag, txn);
            await txn.insert('entry_tags', {'entry_id': entry.id, 'tag_id': tagId});
        }
    });
    return entryId;
  }

  Future<int> deleteEntry(int id) async {
    final db = await database;
    return await db.delete('journal_entries', where: 'id = ?', whereArgs: [id]);
  }

  // Tag CRUD & related
  Future<List<Tag>> getTagsForEntry(int entryId) async {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.rawQuery('''
          SELECT t.* FROM tags t
          INNER JOIN entry_tags et ON t.id = et.tag_id
          WHERE et.entry_id = ?
      ''', [entryId]);
      return List.generate(maps.length, (i) {
          return Tag.fromMap(maps[i]);
      });
  }

  Future<int> _getOrInsertTagId(Tag tag, Transaction txn) async {
      List<Map<String, dynamic>> result = await txn.query('tags', where: 'name = ?', whereArgs: [tag.name]);
      if (result.isNotEmpty) {
          return result.first['id'] as int;
      } else {
          return await txn.insert('tags', tag.toMap());
      }
  }

  Future<Tag> insertTag(Tag tag) async {
      final db = await database;
      int id = await db.insert('tags', tag.toMap(), conflictAlgorithm: ConflictAlgorithm.ignore);
      return Tag(id: id, name: tag.name, color: tag.color, createdAt: tag.createdAt);
  }

  Future<List<Tag>> getTags() async {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query('tags', orderBy: 'name');
      return List.generate(maps.length, (i) {
          return Tag.fromMap(maps[i]);
      });
  }

  Future<int> deleteTag(int id) async {
      final db = await database;
      return await db.delete('tags', where: 'id = ?', whereArgs: [id]);
  }
  
  // Statistics
  Future<Map<String, int>> getMoodBreakdown() async {
    final db = await database;
    final List<Map<String, dynamic>> result = await db.rawQuery(
      'SELECT mood, COUNT(*) as count FROM journal_entries GROUP BY mood'
    );
    return { for (var item in result) item['mood'] : item['count'] };
  }

  Future<List<Map<String, dynamic>>> getEntriesPerMonth() async {
    final db = await database;
    return await db.rawQuery('''
        SELECT strftime('%Y-%m', created_at) as month, COUNT(id) as count
        FROM journal_entries
        GROUP BY month
        ORDER BY month DESC
    ''');
  }
}
