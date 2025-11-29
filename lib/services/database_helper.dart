import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../models/user_model.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'donor_connect.db');
    return await openDatabase(
      path,
      version: 5,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        passwordHash TEXT NOT NULL,
        phoneNumber TEXT,
        bloodType TEXT,
        isDonor INTEGER NOT NULL,
        organsDonating TEXT NOT NULL,
        address TEXT,
        city TEXT,
        state TEXT,
        lastDonationDate TEXT,
        profileImage TEXT
      )
    ''');

    await db.execute('CREATE INDEX email_index ON users(email)');

    // Create rewards table
    await db.execute('''
      CREATE TABLE rewards(
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        points INTEGER NOT NULL,
        rewardType TEXT NOT NULL,
        description TEXT,
        earnedDate TEXT NOT NULL,
        badgeName TEXT,
        badgeIcon TEXT
      )
    ''');

    // Create user_stats table
    await db.execute('''
      CREATE TABLE user_stats(
        userId TEXT PRIMARY KEY,
        totalPoints INTEGER NOT NULL DEFAULT 0,
        totalDonations INTEGER NOT NULL DEFAULT 0,
        badgesEarned INTEGER NOT NULL DEFAULT 0,
        lastDonationDate TEXT,
        currentStreak INTEGER NOT NULL DEFAULT 0,
        longestStreak INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Create donation_requests table
    await db.execute('''
      CREATE TABLE donation_requests(
        id TEXT PRIMARY KEY,
        requesterId TEXT NOT NULL,
        bloodType TEXT,
        organ TEXT,
        urgencyLevel TEXT NOT NULL,
        hospitalName TEXT,
        hospitalAddress TEXT,
        requestDate TEXT NOT NULL,
        status TEXT NOT NULL,
        description TEXT,
        latitude REAL,
        longitude REAL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db
          .execute('ALTER TABLE users ADD COLUMN passwordHash TEXT DEFAULT ""');
    }
    if (oldVersion < 3) {
      // Add new columns for user profile
      await db.execute('ALTER TABLE users ADD COLUMN phoneNumber TEXT');
      await db.execute('ALTER TABLE users ADD COLUMN address TEXT');
      await db.execute('ALTER TABLE users ADD COLUMN city TEXT');
      await db.execute('ALTER TABLE users ADD COLUMN state TEXT');
      await db.execute('ALTER TABLE users ADD COLUMN lastDonationDate TEXT');
      await db.execute('ALTER TABLE users ADD COLUMN profileImage TEXT');

      // Since SQLite doesn't support dropping columns or modifying column nullability,
      // we'll create a new table and migrate the data
      await db.execute('''
        CREATE TABLE users_new(
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          email TEXT NOT NULL UNIQUE,
          passwordHash TEXT NOT NULL,
          phoneNumber TEXT,
          bloodType TEXT,
          isDonor INTEGER NOT NULL,
          organsDonating TEXT NOT NULL,
          address TEXT,
          city TEXT,
          state TEXT,
          lastDonationDate TEXT,
          profileImage TEXT
        )
      ''');

      // Copy the data, excluding the columns we want to drop
      await db.execute('''
        INSERT INTO users_new(
          id, name, email, passwordHash, bloodType, isDonor, organsDonating
        )
        SELECT id, name, email, passwordHash, bloodType, isDonor, organsDonating
        FROM users
      ''');

      // Drop the old table and rename the new one
      await db.execute('DROP TABLE users');
      await db.execute('ALTER TABLE users_new RENAME TO users');

      // Recreate the email index
      await db.execute('CREATE INDEX email_index ON users(email)');
    }
    if (oldVersion < 4) {
      // Create rewards table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS rewards(
          id TEXT PRIMARY KEY,
          userId TEXT NOT NULL,
          points INTEGER NOT NULL,
          rewardType TEXT NOT NULL,
          description TEXT,
          earnedDate TEXT NOT NULL,
          badgeName TEXT,
          badgeIcon TEXT
        )
      ''');

      // Create user_stats table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS user_stats(
          userId TEXT PRIMARY KEY,
          totalPoints INTEGER NOT NULL DEFAULT 0,
          totalDonations INTEGER NOT NULL DEFAULT 0,
          badgesEarned INTEGER NOT NULL DEFAULT 0,
          lastDonationDate TEXT,
          currentStreak INTEGER NOT NULL DEFAULT 0,
          longestStreak INTEGER NOT NULL DEFAULT 0
        )
      ''');
    }
    if (oldVersion < 5) {
      // Create donation_requests table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS donation_requests(
          id TEXT PRIMARY KEY,
          requesterId TEXT NOT NULL,
          bloodType TEXT,
          organ TEXT,
          urgencyLevel TEXT NOT NULL,
          hospitalName TEXT,
          hospitalAddress TEXT,
          requestDate TEXT NOT NULL,
          status TEXT NOT NULL,
          description TEXT,
          latitude REAL,
          longitude REAL
        )
      ''');
    }
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final hash = sha256.convert(bytes);
    return hash.toString();
  }

  Future<void> insertUser(UserModel user, String password) async {
    final db = await database;
    await db.insert(
      'users',
      {
        ...user.toMap(),
        'isDonor': user.isDonor ? 1 : 0,
        'organsDonating': user.organsDonating.join(','),
        'passwordHash': _hashPassword(password),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<UserModel?> authenticateUser(String email, String password) async {
    final db = await database;
    final hashedPassword = _hashPassword(password);

    final maps = await db.query(
      'users',
      where: 'email = ? AND passwordHash = ?',
      whereArgs: [email, hashedPassword],
    );

    if (maps.isEmpty) return null;
    return mapToUser(maps.first);
  }

  Future<UserModel?> getUser(String id) async {
    final db = await database;
    final maps = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isEmpty) return null;
    return mapToUser(maps.first);
  }

  Future<UserModel?> getUserByEmail(String email) async {
    final db = await database;
    final maps = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );

    if (maps.isEmpty) return null;
    return mapToUser(maps.first);
  }

  Future<List<UserModel>> getDonorsByLocation(
      String? city, String? state) async {
    final db = await database;
    String whereClause = 'isDonor = 1';
    List<dynamic> whereArgs = [];

    if (city != null && state != null) {
      whereClause += ' AND city = ? AND state = ?';
      whereArgs.addAll([city, state]);
    } else if (state != null) {
      whereClause += ' AND state = ?';
      whereArgs.add(state);
    }

    final maps = await db.query(
      'users',
      where: whereClause,
      whereArgs: whereArgs,
    );

    return maps.map((map) => mapToUser(map)).toList();
  }

  Future<void> updateUser(UserModel user) async {
    final db = await database;
    await db.update(
      'users',
      {
        ...user.toMap(),
        'isDonor': user.isDonor ? 1 : 0,
        'organsDonating': user.organsDonating.join(','),
      },
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  Future<void> updatePassword(String email, String newPassword) async {
    final db = await database;
    await db.update(
      'users',
      {'passwordHash': _hashPassword(newPassword)},
      where: 'email = ?',
      whereArgs: [email],
    );
  }

  Future<void> deleteUser(String id) async {
    final db = await database;
    await db.delete(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  UserModel mapToUser(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      name: map['name'],
      email: map['email'],
      phoneNumber: map['phoneNumber'],
      bloodType: map['bloodType'],
      isDonor: map['isDonor'] == 1,
      organsDonating: (map['organsDonating'] as String)
          .split(',')
          .where((s) => s.isNotEmpty)
          .toList(),
      address: map['address'],
      city: map['city'],
      state: map['state'],
      lastDonationDate: map['lastDonationDate'] != null
          ? DateTime.parse(map['lastDonationDate'])
          : null,
      profileImage: map['profileImage'],
    );
  }
}
