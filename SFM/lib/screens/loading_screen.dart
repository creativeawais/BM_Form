import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../constants/app_formatters.dart';
import '../constants/app_strings.dart';
import '../models/stock_store.dart';
import '../models/vehicle_loading_model.dart';
import '../widgets/column_totals_bar.dart';
import '../widgets/feed_input_chip.dart';
import '../widgets/vehicle_card.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final store = context.read<StockStore>();
      if (store.stocks.isEmpty) {
        store.loadDate(DateTime.now());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StockStore>();

    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F2),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B5E20),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          AppStrings.loading,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _DateBar(store: store),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: store.isLoading ? null : () => _showVehicleNumberSheet(),
        backgroundColor: const Color(0xFF1B5E20),
        foregroundColor: const Color(0xFFD4A017),
        icon: const Icon(Icons.add, size: 28),
        label: const Text(
          AppStrings.addVehicleNumber,
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: store.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF1B5E20)),
            )
          : Column(
              children: [
                Expanded(
                  child: store.vehicles.isEmpty
                      ? _EmptyLoadingState(onAdd: _showVehicleNumberSheet)
                      : ListView.builder(
                          padding: const EdgeInsets.only(top: 10, bottom: 94),
                          itemCount: store.vehicles.length,
                          itemBuilder: (context, index) {
                            final vehicle = store.vehicles[index];
                            return VehicleCard(
                              key: ValueKey(
                                '${vehicle.date}-${vehicle.vehicleNumber}',
                              ),
                              vehicle: vehicle,
                              onEdit: () => _showFeedEntrySheet(vehicle),
                              onDelete: () => _confirmDelete(vehicle),
                            );
                          },
                        ),
                ),
                ColumnTotalsBar(
                  columnTotals: store.columnTotals,
                  grandTotal: store.grandLoadingTotal,
                ),
              ],
            ),
    );
  }

  Future<void> _showVehicleNumberSheet() async {
    final store = context.read<StockStore>();
    final controller = TextEditingController();

    final vehicleNumber = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: _SheetSurface(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    AppStrings.addVehicleNumber,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: TextField(
                      controller: controller,
                      autofocus: true,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (value) {
                        if (value.trim().isNotEmpty) {
                          Navigator.pop(context, value.trim());
                        }
                      },
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        hintText: '8336',
                        labelText: AppStrings.vehicleNumber,
                        filled: true,
                        fillColor: const Color(0xFFFAF7F2),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFD4A017),
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      final value = controller.text.trim();
                      if (value.isNotEmpty) Navigator.pop(context, value);
                    },
                    icon: const Icon(Icons.arrow_back),
                    label: const Text(AppStrings.continueText),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1B5E20),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    controller.dispose();
    if (vehicleNumber == null || vehicleNumber.isEmpty) return;

    await HapticFeedback.mediumImpact();
    await store.addVehicle(vehicleNumber);
    if (!mounted) return;

    final vehicle = context.read<StockStore>().vehicles.firstWhere(
      (item) => item.vehicleNumber == vehicleNumber,
    );
    _showFeedEntrySheet(vehicle);
  }

  Future<void> _showFeedEntrySheet(VehicleLoadingEntry vehicle) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: DraggableScrollableSheet(
            initialChildSize: 0.82,
            minChildSize: 0.45,
            maxChildSize: 0.94,
            builder: (context, scrollController) {
              return _SheetSurface(
                child: Consumer<StockStore>(
                  builder: (context, store, _) {
                    final current = store.vehicles.firstWhere(
                      (item) => item.vehicleNumber == vehicle.vehicleNumber,
                      orElse: () => vehicle,
                    );
                    return CustomScrollView(
                      controller: scrollController,
                      slivers: [
                        SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.local_shipping_outlined,
                                    color: Color(0xFF1B5E20),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(
                                        current.vehicleNumber,
                                        style: const TextStyle(
                                          fontFamily: 'Roboto',
                                          fontSize: 28,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF1B5E20),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFFD4A017,
                                      ).withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(
                                        _formatNumber(current.rowTotal),
                                        style: const TextStyle(
                                          fontFamily: 'Roboto',
                                          color: Color(0xFFD4A017),
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                AppStrings.enterFeedAmounts,
                                style: TextStyle(
                                  color: Color(0xFF686057),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                        SliverGrid.builder(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                childAspectRatio: 1.28,
                              ),
                          itemCount: StockStore.feedTypes.length,
                          itemBuilder: (context, index) {
                            final feedType = StockStore.feedTypes[index];
                            return FeedInputChip(
                              key: ValueKey(
                                '${current.vehicleNumber}-$feedType',
                              ),
                              feedType: feedType,
                              amount: current.amounts[feedType] ?? 0,
                              onChanged: (value) {
                                store.updateVehicleAmount(
                                  current.vehicleNumber,
                                  feedType,
                                  value,
                                );
                              },
                            );
                          },
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 18)),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(VehicleLoadingEntry vehicle) async {
    final stockStore = context.read<StockStore>();
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(AppStrings.deleteVehicle),
          contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          content: Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(AppStrings.confirmDelete),
                ),
                const SizedBox(height: 10),
                Text(
                  vehicle.vehicleNumber,
                  style: const TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(AppStrings.no),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFC62828),
              ),
              child: const Text(AppStrings.delete),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true && mounted) {
      await HapticFeedback.heavyImpact();
      await stockStore.deleteVehicle(vehicle.vehicleNumber);
    }
  }

  String _formatNumber(double value) {
    return AppFormatters.formatNumber(value);
  }
}

class _DateBar extends StatelessWidget {
  const _DateBar({required this.store});

  final StockStore store;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: AppStrings.previousDate,
            onPressed: store.isLoading ? null : () => store.moveByDays(-1),
            icon: const Icon(Icons.chevron_right),
            color: Colors.white,
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  AppStrings.date,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    store.displayDate,
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: AppStrings.nextDate,
            onPressed: store.isLoading ? null : () => store.moveByDays(1),
            icon: const Icon(Icons.chevron_left),
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}

class _EmptyLoadingState extends StatelessWidget {
  const _EmptyLoadingState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                color: const Color(0xFF1B5E20).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.local_shipping_outlined,
                color: Color(0xFF1B5E20),
                size: 44,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              AppStrings.noVehicleToday,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1B5E20),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text(AppStrings.addVehicleNumber),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1B5E20),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 14,
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetSurface extends StatelessWidget {
  const _SheetSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 22,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(top: false, child: child),
    );
  }
}
