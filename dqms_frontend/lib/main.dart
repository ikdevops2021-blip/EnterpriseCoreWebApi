import 'package:flutter/material.dart';
import 'l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'core/localization/locale_provider.dart';

// Screens & Views Imports
import 'features/auth/screens/login_screen.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/admin/screens/admin_workspace_screen.dart';
import 'features/dashboard/screens/dashboard_screen.dart';
import 'features/admin/widgets/areas_zones_view.dart';
import 'features/admin/widgets/processes_view.dart';
import 'features/admin/widgets/counters_view.dart';
import 'features/admin/widgets/display_templates_view.dart';
import 'features/admin/widgets/staff_roles_view.dart';
import 'features/admin/widgets/user_profiles_view.dart';
import 'features/admin/widgets/tenant_master_view.dart';
import 'features/admin/widgets/config_category_parameters_view.dart';
import 'features/admin/widgets/system_config_view.dart';
import 'features/admin/widgets/notification_config_view.dart';
import 'features/admin/widgets/email_config_view.dart';
import 'features/admin/widgets/analytics_entry_view.dart';
import 'features/admin/widgets/app_logs_view.dart';
import 'features/admin/widgets/navigation_menu_view.dart';
import 'features/admin/widgets/token_transactions_view.dart';
import 'features/admin/widgets/webhook_management_view.dart';
import 'features/admin/widgets/edge_nodes_view.dart';
import 'features/admin/widgets/signage_campaigns_view.dart';
import 'features/admin/widgets/data_residency_view.dart';
import 'features/admin/widgets/feedback_review_view.dart';
import 'features/feedback/screens/public_feedback_screen.dart';

import 'features/customer/kiosk/screens/kiosk_screen.dart';
import 'features/customer/mobile/screens/mobile_tracker_screen.dart';
import 'features/customer/mobile/screens/public_mobile_tracker_screen.dart';
import 'features/customer/appointment/screens/appointment_booking_screen.dart';
import 'features/customer/appointment/screens/appointments_calendar_screen.dart';
import 'features/customer/tv/screens/waiting_room_tv_screen.dart';

import 'features/staff/screens/staff_lobby_screen.dart';
import 'features/staff/screens/counter_operator_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.currentUser;

  // Determine correct home route based on user role
  String homeRoute = '/admin/processes';
  if (user != null) {
    if (user.isStaff) {
      homeRoute = '/staff/lobby';
    } else if (user.roleName == 'Kiosk') {
      homeRoute = '/kiosk';
    }
  }

  return GoRouter(
    initialLocation: authState.isAuthenticated ? homeRoute : '/login',
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/logout',
        builder: (context, state) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref.read(authStateProvider.notifier).logout();
          });
          return const Scaffold(
            backgroundColor: Color(0xFF0F172A),
            body: Center(child: CircularProgressIndicator()),
          );
        },
      ),
      ShellRoute(
        builder: (context, state, child) {
          return AdminWorkspaceScreen(child: child);
        },
        routes: [
          GoRoute(
            path: '/admin/areas',
            builder: (context, state) => const AreasZonesView(),
          ),
          GoRoute(
            path: '/admin/processes',
            builder: (context, state) => const ProcessesView(),
          ),
          GoRoute(
            path: '/admin/token-transactions',
            builder: (context, state) => const TokenTransactionsView(),
          ),
          GoRoute(
            path: '/admin/counters',
            builder: (context, state) => const CountersView(),
          ),
          GoRoute(
            path: '/admin/display-templates',
            builder: (context, state) => const DisplayTemplatesView(),
          ),
          GoRoute(
            path: '/admin/staff',
            builder: (context, state) => const StaffRolesView(),
          ),
          GoRoute(
            path: '/admin/user-profiles',
            builder: (context, state) => const UserProfilesView(),
          ),
          GoRoute(
            path: '/admin/tenants',
            builder: (context, state) => const TenantMasterView(),
          ),
          GoRoute(
            path: '/admin/config-categories',
            builder: (context, state) => const ConfigCategoryParametersView(),
          ),
          GoRoute(
            path: '/admin/system-config',
            builder: (context, state) => const SystemConfigView(),
          ),
          GoRoute(
            path: '/admin/notifications',
            builder: (context, state) => const NotificationConfigView(),
          ),
          GoRoute(
            path: '/admin/email',
            builder: (context, state) => const EmailConfigView(),
          ),
          GoRoute(
            path: '/admin/analytics',
            builder: (context, state) => const AnalyticsEntryView(),
          ),
          GoRoute(
            path: '/admin/logs',
            builder: (context, state) => const AppLogsView(),
          ),
          GoRoute(
            path: '/admin/navigation-menu',
            builder: (context, state) => const NavigationMenuView(),
          ),
          GoRoute(
            path: '/admin/webhooks',
            builder: (context, state) => const WebhookManagementView(),
          ),
          GoRoute(
            path: '/admin/edge-nodes',
            builder: (context, state) => const EdgeNodesView(),
          ),
          GoRoute(
            path: '/admin/signage-campaigns',
            builder: (context, state) => const SignageCampaignsView(),
          ),
          GoRoute(
            path: '/admin/data-residency',
            builder: (context, state) => const DataResidencyView(),
          ),
          GoRoute(
            path: '/admin/feedback',
            builder: (context, state) => const FeedbackReviewView(),
          ),
        ],
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/kiosk',
        builder: (context, state) => const KioskScreen(),
      ),
      GoRoute(
        path: '/mobile',
        builder: (context, state) => const MobileTrackerScreen(),
      ),
      GoRoute(
        path: '/track/:identifier',
        builder: (context, state) {
          final identifier = state.pathParameters['identifier'] ?? '1';
          return PublicMobileTrackerScreen(identifier: identifier);
        },
      ),
      GoRoute(
        path: '/feedback/:surveyGuid',
        builder: (context, state) {
          final guid = state.pathParameters['surveyGuid'] ?? '';
          return PublicFeedbackScreen(surveyGuid: guid);
        },
      ),
      GoRoute(
        path: '/track',
        builder: (context, state) {
          final identifier = state.uri.queryParameters['t'] ?? '1';
          return PublicMobileTrackerScreen(identifier: identifier);
        },
      ),
      GoRoute(
        path: '/appointment',
        builder: (context, state) => const AppointmentBookingScreen(),
      ),
      GoRoute(
        path: '/appointments-calendar',
        builder: (context, state) => const AppointmentsCalendarScreen(),
      ),
      GoRoute(
        path: '/tv',
        builder: (context, state) => const WaitingRoomTvScreen(),
      ),
      // Staff Counter Station routes
      GoRoute(
        path: '/staff/lobby',
        builder: (context, state) => const StaffLobbyScreen(),
      ),
      GoRoute(
        path: '/staff/counter',
        builder: (context, state) => const CounterOperatorScreen(),
      ),
      GoRoute(
        path: '/operator',
        builder: (context, state) => const CounterOperatorScreen(),
      ),
    ],
    redirect: (context, state) {
      final isAuthenticated = authState.isAuthenticated;
      final path = state.uri.path;
      final isLoggingIn = path == '/login';
      final isPublicRoute = path.startsWith('/track') || path == '/tv' || path == '/kiosk';

      // Allow public customer screens without login
      if (isPublicRoute) return null;

      if (!isAuthenticated && !isLoggingIn) return '/login';

      if (isAuthenticated && isLoggingIn) {
        // Role-based redirect after login
        if (user != null && user.isStaff) return '/staff/lobby';
        if (user != null && user.roleName == 'Kiosk') return '/kiosk';
        return '/admin/areas';
      }

      // Prevent staff from accessing admin routes
      if (isAuthenticated && user != null && user.isStaff) {
        if (path.startsWith('/admin')) return '/staff/lobby';
      }

      return null;
    },
  );
});

void main() async {
  // Ensure localization is initialized before running the app
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.loadRuntimeConfig();
  // Force loading of generated localization delegate (generated by flutter intl)
  // No additional init required for flutter_tts.
  runApp(const ProviderScope(child: DqmsApp()));
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.loadRuntimeConfig();
  runApp(const ProviderScope(child: DqmsApp()));
}

class DqmsApp extends ConsumerWidget {
  const DqmsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final currentLocale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'DQMS - Digital Queue Management System',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark, // Default Command Center Dark Aesthetic
      routerConfig: router,
      // Dynamic Localization configuration with SharedPreferences persistence
      locale: currentLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    );
  }
}
