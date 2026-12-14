import 'dart:async';

import 'package:flutter/foundation.dart';

import '../constants/app_formatters.dart';
import '../db/database_helper.dart';
import 'daily_stock_model.dart';
import 'vehicle_loading_model.dart';

class StockStore extends ChangeNotifier {
  StockStore({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  static const feedTypes = [
    '21.A',
    '21.AA',
    '21.B',
    '21.C',
    '13.B1',
    '13.B2',
    '13.M',
    '13.PL',
    '12.LG',
    '11.CL',
    '28.SBL',
  ];

  final DatabaseHelper _databaseHelper;
  final Map<String, Timer> _saveTimers = {};

  DateTime selectedDate = DateTime.now();
  List<DailyStock> stocks = [];
  List<VehicleLoadingEntry> vehicles = [];
  Set<String> openingEditableFeeds = {};
  bool isLoading = true;

  String get selectedDateKey => AppFormatters.formatStorageDate(selectedDate);
  String get displayDate => AppFormatters.formatDate(selectedDate);

  double get totalProduction =>
      stocks.fold(0, (sum, stock) => sum + stock.production);

  double get totalLoading =>
      stocks.fold(0, (sum, stock) => sum + stock.loading);

  double get totalLiveStock =>
      stocks.fold(0, (sum, stock) => sum + stock.liveStock);

  Map<String, double> get columnTotals {
    final totals = {for (final feedType in feedTypes) feedType: 0.0};
    for (final vehicle in vehicles) {
      for (final item in vehicle.amounts.entries) {
        totals[item.key] = (totals[item.key] ?? 0) + item.value;
      }
    }
    return totals;
  }

  double get grandLoadingTotal =>
      columnTotals.values.fold(0, (sum, amount) => sum + amount);

  Future<void> loadDate(DateTime date) async {
    isLoading = true;
    selectedDate = DateTime(date.year, date.month, date.day);
    notifyListeners();

    final dateKey = selectedDateKey;
    vehicles = await _databaseHelper.getVehicleLoadingsForDate(
      dateKey,
      feedTypes,
    );
    final existing = await _databaseHelper.getStocksForDate(dateKey);
    final editableFeeds = <String>{};
    final totals = columnTotals;

    if (existing.length == feedTypes.length) {
      stocks = _sortByFeedTypes(
        existing
            .map(
              (stock) => stock.copyWith(
                loading: totals[stock.feedType] ?? stock.loading,
              ),
            )
            .toList(),
      );
      for (final feedType in feedTypes) {
        final previous = await _previousStock(feedType);
        if (previous == null) editableFeeds.add(feedType);
      }
    } else {
      stocks = await Future.wait(
        feedTypes.map((feedType) async {
          final saved = existing.where((stock) => stock.feedType == feedType);
          if (saved.isNotEmpty) {
            final previous = await _previousStock(feedType);
            if (previous == null) editableFeeds.add(feedType);
            return saved.first.copyWith(loading: totals[feedType] ?? 0);
          }

          final previous = await _previousStock(feedType);
          if (previous == null) editableFeeds.add(feedType);
          final stock = DailyStock(
            date: dateKey,
            feedType: feedType,
            openingStock: previous?.liveStock ?? 0,
            production: 0,
            loading: totals[feedType] ?? 0,
          );
          await _databaseHelper.upsertStock(stock);
          return stock;
        }),
      );
    }

    openingEditableFeeds = editableFeeds;
    await _persistCurrentStocks();
    isLoading = false;
    notifyListeners();
  }

  Future<void> moveByDays(int days) {
    return loadDate(selectedDate.add(Duration(days: days)));
  }

  void updateOpeningStock(String feedType, String value) {
    final parsed = _parseNumber(value);
    _replaceStock(feedType, (stock) => stock.copyWith(openingStock: parsed));
  }

  void updateProduction(String feedType, String value) {
    final parsed = _parseNumber(value);
    _replaceStock(feedType, (stock) => stock.copyWith(production: parsed));
  }

  bool canEditOpeningStock(String feedType) =>
      openingEditableFeeds.contains(feedType);

  Future<void> addVehicle(String vehicleNumber) async {
    final cleanNumber = vehicleNumber.trim();
    if (cleanNumber.isEmpty) return;

    final existingIndex = vehicles.indexWhere(
      (vehicle) => vehicle.vehicleNumber == cleanNumber,
    );
    if (existingIndex != -1) return;

    final entry = VehicleLoadingEntry(
      date: selectedDateKey,
      vehicleNumber: cleanNumber,
      amounts: {for (final feedType in feedTypes) feedType: 0},
    );
    vehicles = [entry, ...vehicles];
    notifyListeners();
    await _databaseHelper.upsertVehicleLoading(entry);
    await _syncLoadingTotalsIntoStock();
  }

  Future<void> updateVehicleAmount(
    String vehicleNumber,
    String feedType,
    String value,
  ) async {
    final parsed = _parseNumber(value);
    final nextVehicles = vehicles
        .map((vehicle) {
          if (vehicle.vehicleNumber != vehicleNumber) return vehicle;
          final nextAmounts = Map<String, double>.from(vehicle.amounts);
          nextAmounts[feedType] = parsed;
          return vehicle.copyWith(amounts: nextAmounts);
        })
        .toList(growable: false);

    vehicles = nextVehicles;
    notifyListeners();

    final entry = vehicles.firstWhere(
      (vehicle) => vehicle.vehicleNumber == vehicleNumber,
    );
    await _databaseHelper.upsertVehicleLoading(entry);
    await _syncLoadingTotalsIntoStock();
  }

  Future<void> deleteVehicle(String vehicleNumber) async {
    vehicles = vehicles
        .where((vehicle) => vehicle.vehicleNumber != vehicleNumber)
        .toList(growable: false);
    notifyListeners();
    await _databaseHelper.deleteVehicleLoading(selectedDateKey, vehicleNumber);
    await _syncLoadingTotalsIntoStock();
  }

  Future<DailyStock?> _previousStock(String feedType) async {
    var cursor = selectedDate.subtract(const Duration(days: 1));
    for (var i = 0; i < 366; i++) {
      final dateKey = AppFormatters.formatStorageDate(cursor);
      final stock = await _databaseHelper.getStockForFeed(dateKey, feedType);
      if (stock != null) return stock;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return null;
  }

  void _replaceStock(String feedType, DailyStock Function(DailyStock) update) {
    stocks = stocks
        .map((stock) => stock.feedType == feedType ? update(stock) : stock)
        .toList(growable: false);
    notifyListeners();
    _scheduleSave(feedType);
  }

  void _scheduleSave(String feedType) {
    _saveTimers[feedType]?.cancel();
    _saveTimers[feedType] = Timer(const Duration(milliseconds: 500), () async {
      final stock = stocks.firstWhere((item) => item.feedType == feedType);
      await _databaseHelper.upsertStock(stock);
    });
  }

  Future<void> _syncLoadingTotalsIntoStock() async {
    final totals = columnTotals;
    stocks = stocks
        .map((stock) => stock.copyWith(loading: totals[stock.feedType] ?? 0))
        .toList(growable: false);
    await _persistCurrentStocks();
    notifyListeners();
  }

  Future<void> _persistCurrentStocks() async {
    for (final stock in stocks) {
      await _databaseHelper.upsertStock(stock);
    }
  }

  List<DailyStock> _sortByFeedTypes(List<DailyStock> rows) {
    return [...rows]..sort(
      (a, b) => feedTypes
          .indexOf(a.feedType)
          .compareTo(feedTypes.indexOf(b.feedType)),
    );
  }

  double _parseNumber(String value) {
    return double.tryParse(value.replaceAll(',', '').trim()) ?? 0;
  }

  @override
  void dispose() {
    for (final timer in _saveTimers.values) {
      timer.cancel();
    }
    super.dispose();
  }
}
