import 'package:flutter_test/flutter_test.dart';
import 'package:sfm/models/daily_stock_model.dart';
import 'package:sfm/models/vehicle_loading_model.dart';

void main() {
  test('live stock is opening plus production minus loading', () {
    const stock = DailyStock(
      date: '2026-06-27',
      feedType: '21.A',
      openingStock: 1000,
      production: 1000,
      loading: 900,
    );

    expect(stock.liveStock, 1100);
  });

  test('vehicle row total sums all feed amounts', () {
    const vehicle = VehicleLoadingEntry(
      date: '2026-06-27',
      vehicleNumber: '8336',
      amounts: {'21.A': 100, '21.AA': 50, '21.B': 200},
    );

    expect(vehicle.rowTotal, 350);
  });
}
