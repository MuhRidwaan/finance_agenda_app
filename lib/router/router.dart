import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/dio_client.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/notifications/providers/notification_provider.dart';
import '../features/savings/data/saving_model.dart';
import '../features/agendas/data/agenda_model.dart';
import '../screens/agendas/agenda_detail_screen.dart';
import '../screens/agendas/agendas_screen.dart';
import '../screens/budget/budget_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/reports/reports_screen.dart';
import '../screens/savings/saving_detail_screen.dart';
import '../screens/savings/savings_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/transactions/transactions_screen.dart';
import '../screens/wedding/wedding_screen.dart';
import '../screens/wallets/wallets_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: notifier,
    redirect: (context, state) async {
      final token =
          await ref.read(secureStorageProvider).safeRead(key: kTokenKey);
      final hasToken = token != null && token.isNotEmpty;
      final path = state.uri.path;
      final isAuthRoute = path == '/login' || path == '/register';

      if (!hasToken && !isAuthRoute) return '/login';
      if (hasToken && isAuthRoute) return '/dashboard';
      return null;
    },
    routes: [
      // ── Auth routes ───────────────────────────────────────────────────
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // ── Standalone routes (outside shell) ────────────────────────────
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/budget',
        builder: (context, state) => const BudgetScreen(),
      ),
      GoRoute(
        path: '/reports',
        builder: (context, state) => const ReportsScreen(),
      ),
      GoRoute(
        path: '/wallets',
        builder: (context, state) => const WalletsScreen(),
      ),
      GoRoute(
        path: '/savings/:id/detail',
        builder: (context, state) {
          final goal = state.extra as SavingGoal;
          return SavingDetailScreen(goal: goal);
        },
      ),
      GoRoute(
        path: '/wedding',
        builder: (context, state) => const WeddingScreen(),
      ),
      GoRoute(
        path: '/agendas/:id/detail',
        builder: (context, state) {
          final agenda = state.extra as Agenda;
          return AgendaDetailScreen(agenda: agenda);
        },
      ),

      // ── Main app shell ────────────────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          // Branch 0 — Beranda
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/dashboard',
              builder: (context, state) => const DashboardScreen(),
            ),
          ]),
          // Branch 1 — Transaksi
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/transactions',
              builder: (context, state) => const TransactionsScreen(),
            ),
          ]),
          // Branch 2 — Tabungan
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/savings',
              builder: (context, state) => const SavingsScreen(),
            ),
          ]),
          // Branch 3 — Agenda
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/agendas',
              builder: (context, state) => const AgendasScreen(),
            ),
          ]),
          // Branch 4 — Pengaturan
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/settings',
              builder: (context, state) => const SettingsScreen(),
            ),
          ]),
        ],
      ),
    ],
  );
});

class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(this._ref) {
    _ref.listen<AuthState>(authNotifierProvider, (_, __) => notifyListeners());
  }

  final Ref _ref;
}

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifState = ref.watch(_notifCountProvider);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Transaksi',
          ),
          const NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings),
            label: 'Tabungan',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Agenda',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: notifState > 0,
              label: Text('$notifState'),
              child: const Icon(Icons.settings_outlined),
            ),
            selectedIcon: const Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}

final _notifCountProvider = Provider<int>((ref) {
  return ref.watch(notificationNotifierProvider).unreadCount;
});
