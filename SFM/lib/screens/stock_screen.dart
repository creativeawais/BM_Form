import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_strings.dart';
import '../models/stock_store.dart';
import '../widgets/feed_card.dart';
import '../widgets/total_summary_card.dart';

class StockScreen extends StatefulWidget {
  const StockScreen({super.key});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StockStore>().loadDate(DateTime.now());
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
        title: Text(
          AppStrings.stock,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _DateBar(store: store),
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
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 10, bottom: 10),
                    itemCount: store.stocks.length,
                    itemBuilder: (context, index) {
                      return FeedCard(stock: store.stocks[index], store: store);
                    },
                  ),
                ),
                TotalSummaryCard(
                  totalProduction: store.totalProduction,
                  totalLoading: store.totalLoading,
                  totalLiveStock: store.totalLiveStock,
                ),
              ],
            ),
    );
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
