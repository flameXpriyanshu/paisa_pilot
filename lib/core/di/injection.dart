import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/assistant/data/command_repository.dart';
import '../../features/assistant/presentation/voice_command_cubit.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/chat/data/chat_repository.dart';
import '../../features/chat/presentation/bloc/chat_bloc.dart';
import '../../features/expenses/data/expense_repository.dart';
import '../../features/expenses/data/receipt_text_reader.dart';
import '../../features/expenses/presentation/add/add_expense_cubit.dart';
import '../../features/expenses/presentation/home/home_cubit.dart';
import '../../features/expenses/presentation/transactions/transactions_cubit.dart';
import '../../features/settings/data/settings_repository.dart';
import '../../features/settings/presentation/cubit/language_cubit.dart';
import '../../features/settings/presentation/cubit/theme_cubit.dart';
import '../config.dart';
import '../network/dio_client.dart';
import '../network/server_warmup.dart';
import '../voice/device_voice_service.dart';
import '../voice/voice_service.dart';

/// The service locator. Screens ask it for cubits; cubits get their
/// repositories through their constructors (so tests can pass mocks).
final getIt = GetIt.instance;

/// Registers everything once at startup.
///
/// Singletons: one shared instance (repositories, Dio, AuthCubit).
/// Factories: a new instance each time (screen cubits, which are closed
/// when their screen goes away).
Future<void> configureDependencies() async {
  final authRepository = FirebaseAuthRepository(
    googleServerClientId: AppConfig.googleServerClientId,
  );
  try {
    await authRepository.initialize();
  } catch (error) {
    // Email sign-in still works if Google Sign-In is misconfigured.
    debugPrint('Google Sign-In init failed: $error');
  }
  final authCubit = AuthCubit(authRepository);
  final prefs = await SharedPreferences.getInstance();

  getIt
    ..registerSingleton<SettingsRepository>(SettingsRepository(prefs))
    // App-level, like AuthCubit: MaterialApp reads it for the theme.
    ..registerLazySingleton<ThemeCubit>(() => ThemeCubit(getIt()))
    ..registerLazySingleton<LanguageCubit>(() => LanguageCubit(getIt()))
    ..registerSingleton<AuthRepository>(authRepository)
    ..registerSingleton<AuthCubit>(authCubit)
    ..registerLazySingleton<Dio>(
      () => createDio(
        baseUrl: AppConfig.apiBaseUrl,
        tokenProvider: authRepository.idToken,
        onSessionExpired: authCubit.sessionExpired,
        // Read per request, so a language switch applies at once.
        languageProvider: () => getIt<SettingsRepository>().appLanguage,
        voiceGenderProvider: () => getIt<SettingsRepository>().voiceGender,
      ),
    )
    // Its own plain Dio: /health needs no token or language headers.
    ..registerLazySingleton<ServerWarmup>(
      () => ServerWarmup(Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl))),
    )
    ..registerLazySingleton<ExpenseRepository>(() => ExpenseRepository(getIt()))
    ..registerLazySingleton<ReceiptTextReader>(MlKitReceiptTextReader.new)
    ..registerLazySingleton<ChatRepository>(() => ChatRepository(getIt()))
    ..registerLazySingleton<CommandRepository>(() => CommandRepository(getIt()))
    ..registerLazySingleton<VoiceService>(() => DeviceVoiceService(getIt()))
    ..registerFactory<HomeCubit>(() => HomeCubit(getIt(), getIt()))
    ..registerFactory<TransactionsCubit>(() => TransactionsCubit(getIt()))
    ..registerFactory<AddExpenseCubit>(() => AddExpenseCubit(getIt(), getIt()))
    ..registerFactory<ChatBloc>(() => ChatBloc(getIt()))
    ..registerFactory<VoiceCommandCubit>(() => VoiceCommandCubit(getIt()));
}
