import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'constants/app_strings.dart';
import 'screens/history_screen.dart';
import 'models/stock_store.dart';
import 'screens/loading_screen.dart';
import 'screens/stock_screen.dart';

void main() {
  runApp(const SfmApp());
}

class SfmApp extends StatelessWidget {
  const SfmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => StockStore(),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          title: AppStrings.appTitle,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('ur', 'PK'), Locale('en', 'US')],
          locale: const Locale('ur', 'PK'),
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1B5E20),
              primary: const Color(0xFF1B5E20),
              secondary: const Color(0xFFD4A017),
              surface: Colors.white,
            ),
            scaffoldBackgroundColor: const Color(0xFFFAF7F2),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF1B5E20),
              foregroundColor: Colors.white,
            ),
            fontFamily: 'NotoNastaliqUrdu',
            inputDecorationTheme: const InputDecorationTheme(
              border: OutlineInputBorder(),
            ),
          ),
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: const _SplashGate(child: SfmHome()),
        ),
      ),
    );
  }
}

class SfmHome extends StatefulWidget {
  const SfmHome({super.key});

  @override
  State<SfmHome> createState() => _SfmHomeState();
}

class _SfmHomeState extends State<SfmHome> {
  int _currentIndex = 0;

  static const _screens = [StockScreen(), LoadingScreen(), HistoryScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFF1B5E20).withValues(alpha: 0.14),
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.inventory_2_outlined),
            selectedIcon: const Icon(
              Icons.inventory_2,
              color: Color(0xFF1B5E20),
            ),
            label: AppStrings.stock,
          ),
          NavigationDestination(
            icon: const Icon(Icons.local_shipping_outlined),
            selectedIcon: const Icon(
              Icons.local_shipping,
              color: Color(0xFF1B5E20),
            ),
            label: AppStrings.loading,
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            selectedIcon: const Icon(
              Icons.calendar_month,
              color: Color(0xFF1B5E20),
            ),
            label: AppStrings.history,
          ),
        ],
      ),
    );
  }
}

class _SplashGate extends StatefulWidget {
  const _SplashGate({required this.child});

  final Widget child;

  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> {
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _showSplash = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      child: _showSplash
          ? const _AppSplash()
          : KeyedSubtree(key: const ValueKey('home'), child: widget.child),
    );
  }
}

class _AppSplash extends StatelessWidget {
  const _AppSplash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF1B5E20),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image(image: AssetImage('assets/icon/sfm_splash.png'), width: 220),
            SizedBox(height: 8),
            Text(
              AppStrings.appUrduName,
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
