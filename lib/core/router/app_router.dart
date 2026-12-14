import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/animals/presentation/animal_analytics_screen.dart';
import '../../features/animals/presentation/animal_form_screen.dart';
import '../../features/animals/presentation/animal_list_screen.dart';
import '../../features/animals/presentation/animal_profile_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/customers/presentation/customer_detail_screen.dart';
import '../../features/customers/presentation/customer_form_screen.dart';
import '../../features/customers/presentation/customer_statement_screen.dart';
import '../../features/customers/presentation/customers_list_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/expenses/presentation/category_management_screen.dart';
import '../../features/expenses/presentation/expenses_list_screen.dart';
import '../../features/feed/presentation/daily_feed_entry_screen.dart';
import '../../features/feed/presentation/feed_rates_screen.dart';
import '../../features/feed/presentation/feed_records_screen.dart';
import '../../features/medicines/presentation/medicine_form_screen.dart';
import '../../features/medicines/presentation/medicines_list_screen.dart';
import '../../features/milk/presentation/bulk_milk_entry_screen.dart';
import '../../features/milk/presentation/milk_records_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/reports/presentation/animal_profitability_report_screen.dart';
import '../../features/reports/presentation/expenses_report_screen.dart';
import '../../features/reports/presentation/milk_production_report_screen.dart';
import '../../features/reports/presentation/milk_sales_report_screen.dart';
import '../../features/reports/presentation/profit_loss_report_screen.dart';
import '../../features/reports/presentation/reports_hub_screen.dart';
import '../../features/sales/presentation/sales_screen.dart';
import '../../features/settings/presentation/about_screen.dart';
import '../../features/settings/presentation/audit_log_screen.dart';
import '../../features/settings/presentation/change_password_screen.dart';
import '../../features/settings/presentation/default_values_screen.dart';
import '../../features/settings/presentation/farm_info_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/suppliers/presentation/supplier_detail_screen.dart';
import '../../features/suppliers/presentation/supplier_form_screen.dart';
import '../../features/suppliers/presentation/suppliers_list_screen.dart';
import '../../features/treatments/presentation/treatment_form_screen.dart';
import '../../features/treatments/presentation/treatments_list_screen.dart';
import '../../features/vaccinations/presentation/vaccinations_list_screen.dart';
import '../../features/workers/presentation/worker_detail_screen.dart';
import '../../features/workers/presentation/worker_form_screen.dart';
import '../../features/workers/presentation/workers_list_screen.dart';
import '../../features/shell/presentation/app_shell.dart';
import '../../features/users/presentation/users_screen.dart';
import '../widgets/splash_screen.dart';
import 'go_router_refresh_stream.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: GoRouterRefreshStream(authRepository.authStateChanges),
    redirect: (context, state) {
      final matchedLocation = state.matchedLocation;

      // Wait for the initial GoTrue stream event before deciding anything,
      // so the login screen never flashes while a persisted session is
      // still being restored.
      if (!authRepository.sessionRestored) {
        return matchedLocation == '/splash' ? null : '/splash';
      }

      final hasSession = authRepository.currentSession != null;

      if (!hasSession) {
        return matchedLocation == '/login' ? null : '/login';
      }

      if (matchedLocation == '/login' || matchedLocation == '/splash') {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/users',
        builder: (context, state) => const UsersScreen(),
      ),
      GoRoute(
        path: '/animals/add',
        builder: (context, state) => const AnimalFormScreen(),
      ),
      GoRoute(
        path: '/animals/analytics',
        builder: (context, state) => const AnimalAnalyticsScreen(),
      ),
      GoRoute(
        path: '/animals/:id/edit',
        builder: (context, state) {
          return AnimalFormScreen(animalId: state.pathParameters['id']!);
        },
      ),
      GoRoute(
        path: '/animals/:id',
        builder: (context, state) {
          return AnimalProfileScreen(animalId: state.pathParameters['id']!);
        },
      ),
      GoRoute(
        path: '/milk/add',
        builder: (context, state) => const BulkMilkEntryScreen(),
      ),
      GoRoute(
        path: '/feed',
        builder: (context, state) => const FeedRecordsScreen(),
      ),
      GoRoute(
        path: '/feed/entry',
        builder: (context, state) => const DailyFeedEntryScreen(),
      ),
      GoRoute(
        path: '/feed/rates',
        builder: (context, state) => const FeedRatesScreen(),
      ),
      GoRoute(
        path: '/customers',
        builder: (context, state) => const CustomersListScreen(),
      ),
      GoRoute(
        path: '/customers/add',
        builder: (context, state) => const CustomerFormScreen(),
      ),
      GoRoute(
        path: '/customers/:id/edit',
        builder: (context, state) => CustomerFormScreen(customerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/customers/:id/statement',
        builder: (context, state) => CustomerStatementScreen(customerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/customers/:id',
        builder: (context, state) => CustomerDetailScreen(customerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/medicines',
        builder: (context, state) => const MedicinesListScreen(),
      ),
      GoRoute(
        path: '/medicines/add',
        builder: (context, state) => const MedicineFormScreen(),
      ),
      GoRoute(
        path: '/medicines/:id/edit',
        builder: (context, state) => MedicineFormScreen(medicineId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/treatments/add',
        builder: (context, state) => TreatmentFormScreen(lockedAnimalId: state.uri.queryParameters['animalId']),
      ),
      GoRoute(
        path: '/treatments/:id/edit',
        builder: (context, state) => TreatmentFormScreen(treatmentId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/treatments',
        builder: (context, state) => const TreatmentsListScreen(),
      ),
      GoRoute(
        path: '/vaccinations',
        builder: (context, state) => const VaccinationsListScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/suppliers',
        builder: (context, state) => const SuppliersListScreen(),
      ),
      GoRoute(
        path: '/suppliers/add',
        builder: (context, state) => const SupplierFormScreen(),
      ),
      GoRoute(
        path: '/suppliers/:id/edit',
        builder: (context, state) => SupplierFormScreen(supplierId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/suppliers/:id',
        builder: (context, state) => SupplierDetailScreen(supplierId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/expenses',
        builder: (context, state) => const ExpensesListScreen(),
      ),
      GoRoute(
        path: '/expenses/categories',
        builder: (context, state) => const CategoryManagementScreen(),
      ),
      GoRoute(
        path: '/workers',
        builder: (context, state) => const WorkersListScreen(),
      ),
      GoRoute(
        path: '/workers/add',
        builder: (context, state) => const WorkerFormScreen(),
      ),
      GoRoute(
        path: '/workers/:id/edit',
        builder: (context, state) => WorkerFormScreen(workerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/workers/:id',
        builder: (context, state) => WorkerDetailScreen(workerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/reports/milk-production',
        builder: (context, state) => const MilkProductionReportScreen(),
      ),
      GoRoute(
        path: '/reports/milk-sales',
        builder: (context, state) => const MilkSalesReportScreen(),
      ),
      GoRoute(
        path: '/reports/expenses',
        builder: (context, state) => const ExpensesReportScreen(),
      ),
      GoRoute(
        path: '/reports/profit-loss',
        builder: (context, state) => const ProfitLossReportScreen(),
      ),
      GoRoute(
        path: '/reports/animal-profitability',
        builder: (context, state) => const AnimalProfitabilityReportScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/settings/farm-info',
        builder: (context, state) => const FarmInfoScreen(),
      ),
      GoRoute(
        path: '/settings/default-values',
        builder: (context, state) => const DefaultValuesScreen(),
      ),
      GoRoute(
        path: '/settings/change-password',
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: '/settings/about',
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: '/settings/audit-log',
        builder: (context, state) => const AuditLogScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/animals',
                builder: (context, state) => const AnimalListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/milk',
                builder: (context, state) => const MilkRecordsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/sales',
                builder: (context, state) => const SalesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reports',
                builder: (context, state) => const ReportsHubScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
