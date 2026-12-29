import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/auth_controller.dart';
import '../../features/auth/pages/change_password_page.dart';
import '../../features/auth/pages/login_page.dart';
import '../../features/auth/pages/profile_page.dart';
import '../../features/auth/pages/splash_page.dart';
import '../../features/dealer/account/account_page.dart';
import '../../features/dealer/account/invoice_page.dart';
import '../../features/dealer/account/statement_page.dart';
import '../../features/dealer/cars/car_details_page.dart';
import '../../features/dealer/cars/cars_page.dart';
import '../../features/dealer/cars/pick_car_page.dart';
import '../../features/dealer/dealer_notifications_page.dart';
import '../../features/dealer/home/home_page.dart';
import '../../features/dealer/inventory/challenge_page.dart';
import '../../features/dealer/inventory/inventory_page.dart';
import '../../features/dealer/returns/new_return_page.dart';
import '../../features/dealer/returns/returns_page.dart';
import '../../features/dealer/sales/sale_page.dart';
import '../../features/dealer/sales/sell_page.dart';
import '../../features/dealer/shipments/receipt_code_page.dart';
import '../../features/dealer/shipments/refuse_page.dart';
import '../../features/documents/document_page.dart';
import '../../features/warehouse/delivery/deliver_page.dart';
import '../../features/warehouse/delivery/fail_page.dart';
import '../../features/warehouse/delivery/shipment_page.dart';
import '../../features/warehouse/delivery/shipments_page.dart';
import '../../features/warehouse/delivery/stopped_page.dart';
import '../../features/warehouse/home/account_page.dart';
import '../../features/warehouse/home/home_page.dart';
import '../../features/warehouse/release/release_page.dart';
import '../../features/warehouse/returns/receive_return_page.dart';
import '../../features/warehouse/returns/returns_page.dart';
import '../../features/warehouse/stock/car_page.dart';
import '../../features/warehouse/stock/stock_page.dart';
import '../../features/warehouse/trips/trips_page.dart';
import '../../features/warehouse/warehouse_notifications_page.dart';
import '../../models/session.dart';
import '../../providers.dart';
import '../widgets/app_icon.dart';
import '../widgets/tabs.dart';

/// Where a person may be, by the state of the session. Null means: stay.
String? redirectFor(AuthState auth, {required bool splashSeen, required String at}) {
  if (!splashSeen || auth is Starting) return at == '/start' ? null : '/start';
  if (auth is! SignedIn) return at == '/login' ? null : '/login';
  if (auth.me.mustChangePassword) return at == '/new-password' ? null : '/new-password';
  final warehouse = auth.me.accountType == AccountType.warehouse;
  final home = warehouse ? '/warehouse' : '/home';
  if (const {'/', '/start', '/login', '/new-password'}.contains(at)) return home;
  const shared = {'/password', '/profile'};
  // Each account type has its own pages. The server checks the same on every call.
  return at.startsWith('/warehouse') == warehouse || shared.contains(at) ? null : home;
}

final routerProvider = Provider<GoRouter>((ref) {
  final changes = ValueNotifier(0);
  ref
    ..listen(authControllerProvider, (_, _) => changes.value++)
    ..listen(splashSeenProvider, (_, _) => changes.value++)
    ..onDispose(changes.dispose);

  final root = GlobalKey<NavigatorState>();
  GoRoute page(String path, Widget Function(GoRouterState state) build) =>
      GoRoute(path: path, parentNavigatorKey: root, builder: (_, state) => build(state));
  String id(GoRouterState state, [String name = 'id']) => state.pathParameters[name]!;

  final router = GoRouter(
    navigatorKey: root,
    initialLocation: '/start',
    refreshListenable: changes,
    debugLogDiagnostics: false,
    redirect: (_, state) => redirectFor(ref.read(authControllerProvider), splashSeen: ref.read(splashSeenProvider), at: state.matchedLocation),
    routes: [
      GoRoute(path: '/start', builder: (_, _) => const SplashPage()),
      GoRoute(path: '/login', pageBuilder: (_, state) => _fade(state, const LoginPage())),
      GoRoute(path: '/new-password', builder: (_, _) => const ChangePasswordPage(forced: true)),
      page('/password', (_) => const ChangePasswordPage()),
      page('/profile', (_) => const ProfilePage()),

      // Dealer
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => _Shell(shell, const [
          (icon: AppIcon.home, label: 'الرئيسية'),
          (icon: AppIcon.category, label: 'سياراتي'),
          (icon: AppIcon.cashWallet, label: 'الحساب'),
        ]),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const DealerHomePage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/cars', builder: (_, _) => const CarsPage())]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/account', builder: (_, _) => const DealerAccountPage(), routes: [
              GoRoute(
                  path: 'statement',
                  builder: (_, state) {
                    final tab = StatementTab.values.where((tab) => tab.name == state.uri.queryParameters['tab']).firstOrNull ?? StatementTab.movements;
                    return StatementPage(key: ValueKey(tab), tab: tab);
                  }),
            ]),
          ]),
        ],
      ),
      page('/shipments/:id', (state) => ReceiptCodePage(id(state))),
      page('/shipments/:id/refuse', (state) => RefusePage(id(state))),
      page('/cars/:id', (state) => CarDetailsPage(id(state))),
      page('/cars/:id/photos', (state) => CarPhotosPage(id(state))),
      page('/cars/:id/sell', (state) => SellPage(id(state))),
      page('/sell', (_) => PickCarPage(title: 'تسجيل بيع', subtitle: 'اختر السيارة', next: (car) => '/cars/$car/sell')),
      page('/sales/:id', (state) => SalePage(id(state))),
      page('/sales/:id/sent', (state) => SaleSentPage(id(state))),
      page('/sales/:id/edit', (state) => CorrectSalePage(id(state))),
      page('/returns', (_) => const ReturnsPage()),
      page('/returns/pick', (_) => PickCarPage(title: 'طلب إرجاع جديد', subtitle: 'الخطوة 1 من 2', next: (car) => '/returns/new?car=$car')),
      page('/returns/new', (state) => NewReturnPage(state.uri.queryParameters['car']!)),
      page('/returns/:id', (state) => ReturnPage(id(state))),
      page('/inventory', (_) => const InventoryPage()),
      page('/inventory/all', (_) => const InventoryListPage()),
      page('/inventory/:id', (state) => InventoryRequestPage(id(state))),
      page('/inventory/:id/:item', (state) => ChallengePage(id(state), id(state, 'item'), key: ValueKey(id(state, 'item')))),
      page('/invoices/:id', (state) => InvoicePage(id(state))),
      page('/documents/:id', (state) => DocumentPage(id(state))),
      page('/notifications', (_) => const DealerNotificationsPage()),

      // Warehouse
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => _Shell(shell, const [
          (icon: AppIcon.home, label: 'الرئيسية'),
          (icon: AppIcon.warehouse, label: 'المخزن'),
          (icon: AppIcon.swap, label: 'نقلاتي'),
        ]),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/warehouse', builder: (_, _) => const WarehouseHomePage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/warehouse/stock', builder: (_, _) => const StockPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/warehouse/trips', builder: (_, _) => const TripsPage())]),
        ],
      ),
      page('/warehouse/release', (state) => ReleasePage(chassis: state.uri.queryParameters['car'])),
      page('/warehouse/shipments', (_) => const ShipmentsPage()),
      page('/warehouse/shipments/:id', (state) => ShipmentPage(id(state))),
      page('/warehouse/shipments/:id/deliver', (state) => DeliverPage(id(state))),
      page('/warehouse/shipments/:id/fail', (state) => FailPage(id(state))),
      page('/warehouse/shipments/:id/stopped', (state) => StoppedPage(id(state))),
      page('/warehouse/cars/:id', (state) => WarehouseCarPage(id(state))),
      page('/warehouse/returns', (_) => const WarehouseReturnsPage()),
      page('/warehouse/returns/:id', (state) => ReceiveReturnPage(id(state))),
      page('/warehouse/documents/:id', (state) => DocumentPage(id(state))),
      page('/warehouse/notifications', (_) => const WarehouseNotificationsPage()),
      page('/warehouse/account', (_) => const WarehouseAccountPage()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

CustomTransitionPage<void> _fade(GoRouterState state, Widget child) => CustomTransitionPage(
    key: state.pageKey, child: child, transitionDuration: const Duration(milliseconds: 350), transitionsBuilder: (_, motion, _, child) => FadeTransition(opacity: motion, child: child));

/// The main pages of one account type, with the bar that switches between them.
class _Shell extends StatelessWidget {
  const _Shell(this.shell, this.tabs);

  final StatefulNavigationShell shell;
  final List<({AppIcon icon, String label})> tabs;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: shell,
        bottomNavigationBar: BottomTabs(items: tabs, index: shell.currentIndex, onSelected: (index) => shell.goBranch(index, initialLocation: true)),
      );
}
