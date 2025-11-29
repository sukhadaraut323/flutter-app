import 'package:sqflite/sqflite.dart';
import '../models/donation_request.dart';
import 'database_helper.dart';

class RequestService {
  final DatabaseHelper _db = DatabaseHelper();

  Future<void> createRequest(DonationRequest request) async {
    final db = await _db.database;
    await db.insert(
      'donation_requests',
      request.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DonationRequest>> getRequestsByUser(String requesterId) async {
    final db = await _db.database;
    final maps = await db.query(
      'donation_requests',
      where: 'requesterId = ?',
      whereArgs: [requesterId],
      orderBy: 'requestDate DESC',
    );
    return maps.map((m) => DonationRequest.fromMap(m)).toList();
  }

  Future<List<DonationRequest>> getActiveRequests({String? city, String? state}) async {
    final db = await _db.database;
    final maps = await db.query(
      'donation_requests',
      where: 'status = ?',
      whereArgs: ['open'],
      orderBy: 'requestDate DESC',
    );
    return maps.map((m) => DonationRequest.fromMap(m)).toList();
  }

  Future<void> updateStatus(String requestId, String status) async {
    final db = await _db.database;
    await db.update(
      'donation_requests',
      {'status': status},
      where: 'id = ?',
      whereArgs: [requestId],
    );
  }
}


