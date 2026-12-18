import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/di/injection.dart';
import 'core/network/server_warmup.dart';
import 'core/router/app_router.dart';
import 'core/strings.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_snack_bar.dart';
import 'core/widgets/empty_state.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/cubit/auth_state.dart';
import 'features/settings/presentation/cubit/language_cubit.dart';
import 'features/settings/presentation/cubit/theme_cubit.dart';
import 'features/settings/presentation/widgets/language_rebuilder.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Hindi month and day names for our own date labels (core/utils/dates).
  await initializeDateFormatting();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error) {
    // Almost always: `flutterfire configure` has not been run yet. Say so
    // on screen instead of leaving a blank app.
    debugPrint('Firebase init failed: $error');
    runApp(const SetupNeededApp());
    return;
  }
  await configureDependencies();
  // Cloud Run sleeps when idle: wake it while the app starts and again
  // after signing in (the warm-up skips repeats within 5 minutes).
  warmUpServer();
  getIt<AuthCubit>().stream.listen((state) {
    if (state is AuthAuthenticated) warmUpServer();
  });
  runApp(
    PaisaPilotApp(
      authCubit: getIt<AuthCubit>(),
      themeCubit: getIt<ThemeCubit>(),
      languageCubit: getIt<LanguageCubit>(),
    ),
  );
}

/// Shown only when Firebase can't start, so a first run on a phone explains
/// itself. It runs before dependencies are set up, so there is no
/// ThemeCubit yet: it simply follows the phone's light/dark setting.
class SetupNeededApp extends StatelessWidget {
  const SetupNeededApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Strings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: Scaffold(
        body: SafeArea(
          child: EmptyState(
            icon: Icons.settings_suggest_outlined,
            message: Strings.firebaseNotConfigured,
          ),
        ),
      ),
    );
  }
}

class PaisaPilotApp extends StatefulWidget {
  const PaisaPilotApp({
    super.key,
    required this.authCubit,
    required this.themeCubit,
    required this.languageCubit,
  });

  final AuthCubit authCubit;
  final ThemeCubit themeCubit;
  final LanguageCubit languageCubit;

  @override
  State<PaisaPilotApp> createState() => _PaisaPilotAppState();
}

class _PaisaPilotAppState extends State<PaisaPilotApp> {
  // Created once: rebuilding the app must not reset navigation.
  late final GoRouter _router = createRouter(widget.authCubit);

  // Built once: switching the theme only swaps which one is used.
  final _lightTheme = AppTheme.light();
  final _darkTheme = AppTheme.dark();

  @override
  Widget build(BuildContext context) {
    // The cubits sit above every screen: Home reads the user's name from
    // AuthCubit and the router redirects on its changes; Settings changes
    // ThemeCubit or LanguageCubit and the whole app repaints right away.
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: widget.authCubit),
        BlocProvider.value(value: widget.themeCubit),
        BlocProvider.value(value: widget.languageCubit),
      ],
      child: LanguageRebuilder(
        builder: (context, locale) => BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) => MaterialApp.router(
            title: Strings.appName,
            debugShowCheckedModeBanner: false,
            theme: _lightTheme,
            darkTheme: _darkTheme,
            themeMode: themeMode,
            // Flutter's own texts (date picker, dialog buttons, tooltips)
            // follow the app language, not the phone's.
            locale: locale,
            supportedLocales: const [Locale('en'), Locale('hi')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            scaffoldMessengerKey: rootMessengerKey,
            routerConfig: _router,
          ),
        ),
      ),
    );
  }
}
