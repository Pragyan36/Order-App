import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import 'go_router_refresh.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/qr_scan/presentation/pages/qr_scan_page.dart';
import '../../features/menu/presentation/pages/menu_page.dart';
import '../../features/menu/presentation/pages/product_detail_page.dart';
import '../../features/cart/presentation/pages/cart_page.dart';
import '../../features/checkout/presentation/pages/checkout_page.dart';
import '../../features/checkout/presentation/pages/order_success_page.dart';
import '../../features/orders/presentation/pages/order_tracking_page.dart';
import '../../features/orders/presentation/pages/order_history_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/admin/presentation/pages/admin_shell_page.dart';
import '../../features/admin/presentation/pages/dashboard_page.dart';
import '../../features/admin/presentation/pages/admin_orders_page.dart';
import '../../features/admin/presentation/pages/tables_page.dart';
import '../../features/admin/presentation/pages/menu_management_page.dart';
import '../../features/admin/presentation/pages/staff_management_page.dart';
import '../../features/admin/presentation/pages/admin_reports_page.dart';
import '../../features/admin/presentation/pages/settings_page.dart';
import '../../features/kitchen/presentation/pages/kitchen_shell_page.dart';
import '../../features/kitchen/presentation/pages/kitchen_page.dart';
import '../../features/staff/presentation/pages/staff_page.dart';
import '../../features/staff/presentation/pages/staff_payments_page.dart';
import '../../features/customer/presentation/pages/customer_shell_page.dart';
import '../../features/tricore/presentation/pages/tricore_shell_page.dart';
import '../../features/tricore/presentation/pages/tricore_dashboard_page.dart';
import '../../features/tricore/presentation/pages/tricore_companies_page.dart';
import '../../features/tricore/presentation/pages/tricore_company_detail_page.dart';
import '../../features/tricore/presentation/pages/tricore_codes_page.dart';
import '../../features/tricore/presentation/pages/tricore_profile_page.dart';
import '../../features/tricore/presentation/pages/tricore_apk_builder_page.dart';
import '../../features/tricore/presentation/pages/company_setup_page.dart';
import '../../features/payment/presentation/pages/payment_page.dart';

class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const home = '/home';
  static const restaurants = '/restaurants';
  static const qrScan = '/qr-scan';
  static const menu = '/menu';
  static const productDetail = '/product/:id';
  static const cart = '/cart';
  static const checkout = '/checkout';
  static const orderSuccess = '/order-success';
  static const orderTracking = '/order-tracking/:id';
  static const orderHistory = '/orders';
  static const profile = '/profile';
  static const payment = '/payment/:orderId';
  static const adminDashboard = '/admin/dashboard';
  static const adminOrders = '/admin/orders';
  static const adminTables = '/admin/tables';
  static const adminMenu = '/admin/menu';
  static const adminStaff = '/admin/staff';
  static const adminReports = '/admin/reports';
  static const adminSettings = '/admin/settings';
  static const adminProfile = '/admin/profile';
  static const kitchen = '/kitchen';
  static const kitchenProfile = '/kitchen/profile';
  static const staff = '/staff';
  static const staffPayments = '/staff/payments';
  static const staffProfile = '/staff/profile';
  static const tricoreDashboard = '/tricore/dashboard';
  static const tricoreCompanies = '/tricore/companies';
  static const tricoreCompanyDetail = '/tricore/companies/:id';
  static const tricoreCodes = '/tricore/codes';
  static const tricoreApkBuilder = '/tricore/apk-builder';
  static const tricoreProfile = '/tricore/profile';
  static const companySetup = '/company-setup';
}

GoRouter createRouter(AuthBloc authBloc) {
  final refresh = GoRouterRefreshStream(authBloc.stream);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, __) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, __) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, __) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.companySetup,
        builder: (context, state) => CompanySetupPage(
          initialLaunchCode: state.uri.queryParameters['code'],
        ),
      ),
      GoRoute(
        path: AppRoutes.restaurants,
        redirect: (_, __) => AppRoutes.home,
      ),
      GoRoute(
        path: AppRoutes.productDetail,
        builder: (context, state) => ProductDetailPage(
          productId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.checkout,
        builder: (_, __) => const CheckoutPage(),
      ),
      GoRoute(
        path: AppRoutes.orderSuccess,
        builder: (context, state) => OrderSuccessPage(
          orderId: state.uri.queryParameters['orderId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.orderTracking,
        builder: (context, state) => OrderTrackingPage(
          orderId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.payment,
        builder: (context, state) => PaymentPage(
          orderId: state.pathParameters['orderId']!,
        ),
      ),
      ShellRoute(
        builder: (context, state, child) => CustomerShellPage(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, __) => const MenuPage(),
          ),
          GoRoute(
            path: AppRoutes.menu,
            redirect: (_, __) => AppRoutes.home,
          ),
          GoRoute(
            path: AppRoutes.qrScan,
            builder: (_, __) => const QrScanPage(),
          ),
          GoRoute(
            path: AppRoutes.orderHistory,
            builder: (_, __) => const OrderHistoryPage(),
          ),
          GoRoute(
            path: AppRoutes.cart,
            builder: (_, __) => const CartPage(),
          ),
          GoRoute(
            path: AppRoutes.profile,
            builder: (_, __) => const ProfilePage(),
          ),
          GoRoute(
            path: AppRoutes.staff,
            builder: (_, __) => const StaffPage(),
          ),
          GoRoute(
            path: AppRoutes.staffPayments,
            builder: (_, __) => const StaffPaymentsPage(),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => AdminShellPage(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.adminDashboard,
            builder: (_, __) => const DashboardPage(),
          ),
          GoRoute(
            path: AppRoutes.adminOrders,
            builder: (_, __) => const AdminOrdersPage(),
          ),
          GoRoute(
            path: AppRoutes.adminTables,
            builder: (_, __) => const TablesPage(),
          ),
          GoRoute(
            path: AppRoutes.adminProfile,
            builder: (_, __) => const SettingsPage(),
          ),
          GoRoute(
            path: AppRoutes.adminMenu,
            builder: (_, __) => const MenuManagementPage(),
          ),
          GoRoute(
            path: AppRoutes.adminStaff,
            builder: (_, __) => const StaffManagementPage(),
          ),
          GoRoute(
            path: AppRoutes.adminReports,
            builder: (_, __) => const AdminReportsPage(),
          ),
          GoRoute(
            path: AppRoutes.adminSettings,
            redirect: (_, __) => AppRoutes.adminProfile,
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => TricoreShellPage(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.tricoreDashboard,
            builder: (_, __) => const TricoreDashboardPage(),
          ),
          GoRoute(
            path: AppRoutes.tricoreCompanies,
            builder: (_, __) => const TricoreCompaniesPage(),
          ),
          GoRoute(
            path: AppRoutes.tricoreCompanyDetail,
            builder: (context, state) => TricoreCompanyDetailPage(
              companyId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: AppRoutes.tricoreCodes,
            builder: (_, __) => const TricoreCodesPage(),
          ),
          GoRoute(
            path: AppRoutes.tricoreApkBuilder,
            builder: (context, state) => TricoreApkBuilderPage(
              initialCode: state.uri.queryParameters['code'],
            ),
          ),
          GoRoute(
            path: AppRoutes.tricoreProfile,
            builder: (_, __) => const TricoreProfilePage(),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => KitchenShellPage(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.kitchen,
            builder: (_, __) => const KitchenPage(),
          ),
          GoRoute(
            path: AppRoutes.kitchenProfile,
            builder: (_, __) => const ProfilePage(),
          ),
        ],
      ),
    ],
    redirect: (context, state) {
      final authState = context.read<AuthBloc>().state;
      final location = state.matchedLocation;
      final publicRoutes = [
        AppRoutes.splash,
        AppRoutes.onboarding,
        AppRoutes.login,
        AppRoutes.companySetup,
      ];

      if (authState is AuthLoading || authState is AuthInitial) {
        if (location == AppRoutes.splash) return null;
        if (location == AppRoutes.login ||
            location == AppRoutes.companySetup) {
          return null;
        }
        return AppRoutes.splash;
      }

      if (authState is AuthError) {
        if (location == AppRoutes.login ||
            location == AppRoutes.companySetup) {
          return null;
        }
        return AppRoutes.login;
      }

      if (authState is AuthOnboarding && location != AppRoutes.onboarding) {
        return AppRoutes.onboarding;
      }

      if (authState is AuthUnauthenticated &&
          location == AppRoutes.onboarding) {
        return AppRoutes.login;
      }

      if (authState is AuthUnauthenticated &&
          !publicRoutes.contains(location)) {
        return AppRoutes.login;
      }

      if (authState is AuthAuthenticated) {
        final role = authState.role.toUpperCase();
        final home = _homeRouteForRole(role);

        if (location.startsWith('/tricore') && role != 'SUPER_ADMIN') {
          return home;
        }
        if (location.startsWith('/admin') && role != 'ADMIN') {
          return home;
        }
        if (location.startsWith('/staff') && role != 'STAFF') {
          return home;
        }
        if (_isCustomerRoute(location) &&
            role != 'CUSTOMER' &&
            role != 'STAFF') {
          return home;
        }
        if (location.startsWith('/kitchen') && role != 'KITCHEN') {
          return home;
        }
      }

      return null;
    },
  );
}

String _homeRouteForRole(String role) {
  switch (role) {
    case 'SUPER_ADMIN':
      return AppRoutes.tricoreDashboard;
    case 'ADMIN':
      return AppRoutes.adminDashboard;
    case 'STAFF':
      return AppRoutes.home;
    case 'KITCHEN':
      return AppRoutes.kitchen;
    default:
      return AppRoutes.home;
  }
}

bool _isCustomerRoute(String location) {
  return location == AppRoutes.home ||
      location.startsWith(AppRoutes.qrScan) ||
      location.startsWith(AppRoutes.orderHistory) ||
      location.startsWith(AppRoutes.cart) ||
      location.startsWith(AppRoutes.profile) ||
      location.startsWith(AppRoutes.checkout) ||
      location.startsWith(AppRoutes.productDetail.split(':').first);
}

late final GoRouter appRouter;
