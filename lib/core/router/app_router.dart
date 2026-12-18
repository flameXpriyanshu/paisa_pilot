import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/auth/presentation/cubit/auth_state.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/chat/presentation/bloc/chat_bloc.dart';
import '../../features/chat/presentation/screens/ask_screen.dart';
import '../../features/expenses/presentation/add/add_expense_cubit.dart';
import '../../features/expenses/presentation/add/screens/confirm_screen.dart';
import '../../features/expenses/presentation/home/home_cubit.dart';
import '../../features/expenses/presentation/home/screens/home_screen.dart';
import '../../features/expenses/presentation/transactions/screens/transactions_screen.dart';
import '../../features/expenses/presentation/transactions/transactions_cubit.dart';
import '../../features/expenses/presentation/transactions/transactions_request.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../di/injection.dart';
import '../voice/voice_service.dart';
import 'app_shell.dart';
import 'route_requests.dart';
import 'routes.dart';
import 'stream_listenable.dart';

/// Where to send the user for a given auth state, or null to stay put.
/// A plain function so it is easy to unit test.
String? authRedirect(AuthState auth, String location) {
  if (auth is AuthInitial) {
    return location == Routes.splash ? null : Routes.splash;
  }
  if (auth is! AuthAuthenticated) {
    return location == Routes.signIn ? null : Routes.signIn;
  }
  if (location == Routes.signIn || location == Routes.splash) {
    return Routes.home;
  }
  return null;
}

/// Three tabs in a [StatefulShellRoute] (each keeps its scroll position and
/// cubit when you switch tabs), plus Sign in and Confirm outside it.
GoRouter createRouter(AuthCubit authCubit) {
  return GoRouter(
    initialLocation: Routes.home,
    refreshListenable: StreamListenable(authCubit.stream),
    redirect: (context, state) =>
        authRedirect(authCubit.state, state.matchedLocation),
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => BlocProvider(
                  create: (_) => getIt<HomeCubit>()..load(),
                  child: const HomeScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.transactions,
                // The query (from the voice assistant) is applied once by the
                // screen; the cubit itself is created once per tab.
                builder: (context, state) => BlocProvider(
                  create: (_) => getIt<TransactionsCubit>()..load(),
                  child: TransactionsScreen(
                    request: TransactionsRequest.fromUri(state.uri),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.ask,
                builder: (context, state) => BlocProvider(
                  create: (_) => getIt<ChatBloc>(),
                  child: AskScreen(
                    question: state.uri.queryParameters[Routes.questionParam],
                    requestId: state.uri.queryParameters[RouteRequests.param],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: Routes.confirm,
        // The cubit is created and closed by add_expense_flow.dart; this
        // route only shares it with the Confirm screen.
        redirect: (context, state) =>
            state.extra is AddExpenseCubit ? null : Routes.home,
        builder: (context, state) => BlocProvider.value(
          value: state.extra! as AddExpenseCubit,
          child: const ConfirmScreen(),
        ),
      ),
      // Top level (not a tab branch), so it covers the bottom bar. The
      // global redirect above already keeps signed-out users out.
      GoRoute(
        path: Routes.settings,
        builder: (context, state) => SettingsScreen(
          settings: getIt(),
          voice: getIt.isRegistered<VoiceService>()
              ? getIt<VoiceService>()
              : null,
        ),
      ),
    ],
  );
}
