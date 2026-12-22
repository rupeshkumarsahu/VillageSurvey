import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'village_survey.db');

    _database = await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE households (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            household_code TEXT UNIQUE,
            house_number TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE members (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            household_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            age INTEGER NOT NULL,
            gender TEXT NOT NULL,
            profession TEXT,
            mobile TEXT,
            is_head INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (household_id)
              REFERENCES households(id)
              ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE INDEX idx_members_household
          ON members(household_id)
        ''');
      },
    );

    return _database!;
  }

  // Add a new household or update an existing one.
  Future<int> saveHousehold({
    int? id,
    required String houseNumber,
    required List<Map<String, dynamic>> members,
  }) async {
    if (members.isEmpty ||
        members.where((m) => m['is_head'] == true).length != 1) {
      throw ArgumentError('Exactly one family head is required.');
    }

    final db = await database;

    return db.transaction((txn) async {
      int householdId;

      if (id == null) {
        householdId = await txn.insert('households', {
          'house_number': houseNumber.trim(),
          'created_at': DateTime.now().toIso8601String(),
        });

        final code = 'HH-${householdId.toString().padLeft(3, '0')}';

        await txn.update(
          'households',
          {'household_code': code},
          where: 'id = ?',
          whereArgs: [householdId],
        );
      } else {
        householdId = id;

        await txn.update(
          'households',
          {'house_number': houseNumber.trim()},
          where: 'id = ?',
          whereArgs: [householdId],
        );

        await txn.delete(
          'members',
          where: 'household_id = ?',
          whereArgs: [householdId],
        );
      }

      for (final member in members) {
        await txn.insert('members', {
          'household_id': householdId,
          'name': member['name'],
          'age': member['age'],
          'gender': member['gender'],
          'profession': member['profession'] ?? '',
          'mobile': member['mobile'] ?? '',
          'is_head': member['is_head'] == true ? 1 : 0,
        });
      }

      return householdId;
    });
  }

  // Get all households and their family members.
  Future<List<Map<String, dynamic>>> getHouseholds({String search = ''}) async {
    final db = await database;

    List<Map<String, dynamic>> households;

    if (search.trim().isEmpty) {
      households = await db.query('households', orderBy: 'id DESC');
    } else {
      households = await db.rawQuery(
        '''
        SELECT DISTINCT h.*
        FROM households h
        LEFT JOIN members m ON m.household_id = h.id
        WHERE h.household_code LIKE ?
           OR h.house_number LIKE ?
           OR m.name LIKE ?
        ORDER BY h.id DESC
      ''',
        ['%${search.trim()}%', '%${search.trim()}%', '%${search.trim()}%'],
      );
    }

    final result = <Map<String, dynamic>>[];

    for (final household in households) {
      final members = await db.query(
        'members',
        where: 'household_id = ?',
        whereArgs: [household['id']],
        orderBy: 'id ASC',
      );

      result.add({...household, 'members': members});
    }

    return result;
  }

  // Get dashboard statistics.
  Future<Map<String, int>> getStatistics() async {
    final db = await database;

    final householdResult = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM households',
    );

    final memberResult = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM members',
    );

    return {
      'households': householdResult.first['total'] as int,
      'members': memberResult.first['total'] as int,
    };
  }

  // Delete a household and its members.
  Future<void> deleteHousehold(int id) async {
    final db = await database;

    await db.delete('households', where: 'id = ?', whereArgs: [id]);
  }

  // Close the database when needed.
  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
