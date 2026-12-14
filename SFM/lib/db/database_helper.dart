import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/daily_stock_model.dart';
import '../models/vehicle_loading_model.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const String tableDailyStock = 'daily_stock';
  static const String tableVehicleLoading = 'vehicle_loading';
  Database? _database;
  String? _databasePath;

  Future<String> get databasePath async {
    if (_databasePath != null) return _databasePath!;
    final dbPath = await getDatabasesPath();
    _databasePath = p.join(dbPath, 'sfm.db');
    return _databasePath!;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;

    final path = await databasePath;
    _database = await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await _createDailyStockTable(db);
        await _createVehicleLoadingTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createVehicleLoadingTable(db);
        }
      },
    );
    return _database!;
  }

  Future<void> _createDailyStockTable(Database db) async {
    await db.execute('''
          CREATE TABLE $tableDailyStock (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            feed_type TEXT NOT NULL,
            opening_stock REAL NOT NULL DEFAULT 0,
            production REAL NOT NULL DEFAULT 0,
            loading REAL NOT NULL DEFAULT 0,
            live_stock REAL NOT NULL DEFAULT 0,
            UNIQUE(date, feed_type)
          )
        ''');
  }

  Future<void> _createVehicleLoadingTable(Database db) async {
    await db.execute('''
          CREATE TABLE IF NOT EXISTS $tableVehicleLoading (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            vehicle_number TEXT NOT NULL,
            feed_type TEXT NOT NULL,
            amount REAL NOT NULL DEFAULT 0,
            UNIQUE(date, vehicle_number, feed_type)
          )
        ''');
  }

  Future<List<DailyStock>> getStocksForDate(String date) async {
    final db = await database;
    final rows = await db.query(
      tableDailyStock,
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'feed_type ASC',
    );
    return rows.map(DailyStock.fromMap).toList();
  }

  Future<Map<String, List<DailyStock>>> getStocksForRange(
    String startDate,
    String endDate,
  ) async {
    final db = await database;
    final rows = await db.query(
      tableDailyStock,
      where: 'date BETWEEN ? AND ?',
      whereArgs: [startDate, endDate],
      orderBy: 'date ASC, feed_type ASC',
    );
    final grouped = <String, List<DailyStock>>{};
    for (final row in rows) {
      final stock = DailyStock.fromMap(row);
      grouped.putIfAbsent(stock.date, () => []).add(stock);
    }
    return grouped;
  }

  Future<DailyStock?> getStockForFeed(String date, String feedType) async {
    final db = await database;
    final rows = await db.query(
      tableDailyStock,
      where: 'date = ? AND feed_type = ?',
      whereArgs: [date, feedType],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DailyStock.fromMap(rows.first);
  }

  Future<void> upsertStock(DailyStock stock) async {
    final db = await database;
    await db.insert(
      tableDailyStock,
      stock.toMap()..remove('id'),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<VehicleLoadingEntry>> getVehicleLoadingsForDate(
    String date,
    List<String> feedTypes,
  ) async {
    final db = await database;
    final rows = await db.query(
      tableVehicleLoading,
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'id DESC',
    );

    final grouped = <String, Map<String, double>>{};
    final vehicleOrder = <String>[];
    for (final row in rows) {
      final vehicleNumber = row['vehicle_number'] as String;
      final feedType = row['feed_type'] as String;
      final amount = (row['amount'] as num).toDouble();

      grouped.putIfAbsent(vehicleNumber, () {
        vehicleOrder.add(vehicleNumber);
        return {for (final feedType in feedTypes) feedType: 0};
      });
      grouped[vehicleNumber]![feedType] = amount;
    }

    return vehicleOrder
        .map(
          (vehicleNumber) => VehicleLoadingEntry(
            date: date,
            vehicleNumber: vehicleNumber,
            amounts: grouped[vehicleNumber]!,
          ),
        )
        .toList(growable: false);
  }

  Future<void> upsertVehicleLoading(VehicleLoadingEntry entry) async {
    final db = await database;
    final batch = db.batch();
    for (final item in entry.amounts.entries) {
      batch.insert(tableVehicleLoading, {
        'date': entry.date,
        'vehicle_number': entry.vehicleNumber,
        'feed_type': item.key,
        'amount': item.value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<void> deleteVehicleLoading(String date, String vehicleNumber) async {
    final db = await database;
    await db.delete(
      tableVehicleLoading,
      where: 'date = ? AND vehicle_number = ?',
      whereArgs: [date, vehicleNumber],
    );
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  Future<void> replaceDatabaseWith(String sourcePath) async {
    await close();
    final destination = File(await databasePath);
    if (await destination.exists()) {
      await destination.delete();
    }
    await File(sourcePath).copy(destination.path);
    _database = null;
  }
}
