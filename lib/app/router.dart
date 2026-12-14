import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:logfitness_membership_flutter/app/features.dart';
import 'package:logfitness_membership_flutter/data/visit/visit_repository.dart';
import 'package:logfitness_membership_flutter/features/attendance/attendance_screen.dart';
import 'package:logfitness_membership_flutter/features/auth/login_screen.dart';
import 'package:logfitness_membership_flutter/features/auth/not_member_screen.dart';
import 'package:logfitness_membership_flutter/features/auth/splash_screen.dart';
import 'package:logfitness_membership_flutter/features/bookings/bookings_screen.dart';
import 'package:logfitness_membership_flutter/features/checkin/scan_screen.dart';
import 'package:logfitness_membership_flutter/features/classes/classes_screen.dart';
import 'package:logfitness_membership_flutter/features/gym_info/gym_info_screen.dart';
import 'package:logfitness_membership_flutter/features/home/home_screen.dart';
import 'package:logfitness_membership_flutter/features/messages/messages_screen.dart';
import 'package:logfitness_membership_flutter/features/payments/payments_screen.dart';
import 'package:logfitness_membership_flutter/features/profile/profile_screen.dart';
import 'package:logfitness_membership_flutter/features/qr/qr_screen.dart';
import 'package:logfitness_membership_flutter/features/shell/member_shell.dart';
import 'package:logfitness_membership_flutter/features/welcome/book_visit_screen.dart';
import 'package:logfitness_membership_flutter/features/welcome/visit_booked_screen.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_screen.dart';
import 'package:logfitness_membership_flutter/supabase/principal.dart';

/// Every route path in the app. Navigate with `context.go(AppRoutes.x)` /
/// `context.push(AppRoutes.messages)`; never hard-code a path string.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String notMember = '/not-member';

  // Guest marketing home (signed out). `bookVisit` and `visitBooked` are
  // nested under `welcome`.
  static const String welcome = '/welcome';
  static const String bookVisit = '/welcome/book';
  static const String visitBooked = '/welcome/booked';

  // Shell tabs (bottom navigation, in order).
  static const String home = '/home';
  static const String classes = '/classes';
  static const String attendance = '/attendance';
  static const String checkin = '/checkin';
  static const String payments = '/payments';
  static const String profile = '/profile';

  // Pushed over the shell (no bottom bar).
  static const String messages = '/messages';
  static const String bookings = '/bookings';
  static const String gymInfo = '/gym-info';
}

/// The screens a signed-out visitor may stay on: the guest home, its booking
/// screens, and the login.
const Set<String> _guestPaths = <String>{
  AppRoutes.welcome,
  AppRoutes.bookVisit,
  AppRoutes.visitBooked,
  AppRoutes.login,
};

/// Screens shown before there is a member. A signed-in member is moved off
/// every one of them to `/home`. Derived from [_guestPaths] so the two cannot
/// drift: `/splash` and `/not-member` are pre-auth but not guest screens (a
/// signed-out user is moved off them -- cold start with no session; signing
/// out from the "not a member" screen).
const Set<String> _preAuthPaths = <String>{
  AppRoutes.splash,
  AppRoutes.notMember,
  ..._guestPaths,
};

/// The single redirect decision. Pure, so it is unit-tested per principal.
/// Navigation only -- RLS is the access boundary.
String? redirectFor(Principal principal, String location) {
  String? go(String target) => location == target ? null : target;

  return switch (principal) {
    PrincipalLoading() => go(AppRoutes.splash),
    // Signed out: the guest home is the front door; /login is one tap away.
    SignedOut() => _guestPaths.contains(location) ? null : AppRoutes.welcome,
    NotMember() => go(AppRoutes.notMember),
    MemberPrincipal() =>
      _preAuthPaths.contains(location) ? AppRoutes.home : null,
  };
}

/// Bumps whenever [principalProvider] changes so [GoRouter] re-evaluates its
/// redirect.
class RouterRefreshNotifier extends ChangeNotifier {
  RouterRefreshNotifier(Ref ref) {
    ref.listen(principalProvider, (previous, next) => notifyListeners());
  }
}

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

/// The app's single [GoRouter]. Feature agents: add sub-routes inside your own
/// tab's `GoRoute(routes: [...])` below, or as a top-level route for a screen
/// that should cover the bottom bar.
final goRouterProvider = Provider<GoRouter>((ref) {
  final RouterRefreshNotifier refresh = RouterRefreshNotifier(ref);
  ref.onDispose(refresh.dispose);

  final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) =>
        redirectFor(ref.read(principalProvider), state.matchedLocation),
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      // Guest home. The booking screens are nested so `go` leaves a back
      // button; their full paths are AppRoutes.bookVisit / visitBooked.
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
        routes: <RouteBase>[
          GoRoute(
            path: 'book',
            builder: (context, state) => const BookVisitScreen(),
          ),
          GoRoute(
            path: 'booked',
            builder: (context, state) => VisitBookedScreen(
              day: parseVisitDay(state.uri.queryParameters['day']),
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.notMember,
        builder: (context, state) => const NotMemberScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MemberShell(navigationShell: shell),
        branches: <StatefulShellBranch>[
          for (final MemberTab tab in enabledTabs) _branchFor(tab),
        ],
      ),
      // Pushed over the shell: reachable from Home / Profile.
      GoRoute(
        path: AppRoutes.messages,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MessagesScreen(),
      ),
      GoRoute(
        path: AppRoutes.gymInfo,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const GymInfoScreen(),
      ),
      if (kClassesEnabled)
        GoRoute(
          path: AppRoutes.bookings,
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => const BookingsScreen(),
        ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _branchFor(MemberTab tab) {
  final (String path, Widget Function() screen) = switch (tab) {
    MemberTab.home => (AppRoutes.home, () => const HomeScreen()),
    MemberTab.classes => (AppRoutes.classes, () => const ClassesScreen()),
    MemberTab.attendance => (
      AppRoutes.attendance,
      () => const AttendanceScreen(),
    ),
    MemberTab.checkin => (
      AppRoutes.checkin,
      () => kShowMemberQr ? const QrScreen() : const ScanCheckInScreen(),
    ),
    MemberTab.payments => (AppRoutes.payments, () => const PaymentsScreen()),
    MemberTab.profile => (AppRoutes.profile, () => const ProfileScreen()),
  };
  return StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(path: path, builder: (context, state) => screen()),
    ],
  );
}
