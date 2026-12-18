import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:paisa_pilot/core/models/expense_category.dart';
import 'package:paisa_pilot/core/network/api_failure.dart';
import 'package:paisa_pilot/features/assistant/data/command_repository.dart';
import 'package:paisa_pilot/features/assistant/data/voice_command.dart';
import 'package:paisa_pilot/features/assistant/presentation/voice_command_cubit.dart';
import 'package:paisa_pilot/features/assistant/presentation/voice_command_state.dart';

class _MockCommandRepository extends Mock implements CommandRepository {}

void main() {
  late _MockCommandRepository repository;

  setUp(() => repository = _MockCommandRepository());

  const food = 'खाने के लेन-देन दिखाओ';

  blocTest<VoiceCommandCubit, VoiceCommandState>(
    'a quick command never calls the server',
    build: () => VoiceCommandCubit(repository),
    act: (cubit) => cubit.submit('डार्क मोड'),
    expect: () => [
      const VoiceCommandState(
        status: VoiceCommandStatus.understanding,
        transcript: 'डार्क मोड',
      ),
      const VoiceCommandState(
        status: VoiceCommandStatus.done,
        transcript: 'डार्क मोड',
        command: VoiceCommand(
          VoiceAction.setTheme,
          text: 'डार्क मोड',
          theme: ThemeMode.dark,
        ),
      ),
    ],
    verify: (_) => verifyNever(() => repository.classify(any())),
  );

  blocTest<VoiceCommandCubit, VoiceCommandState>(
    "uses the server's answer",
    setUp: () => when(() => repository.classify(food)).thenAnswer(
      (_) async => const VoiceCommand(
        VoiceAction.showTransactions,
        text: food,
        search: 'Swiggy',
      ),
    ),
    build: () => VoiceCommandCubit(repository),
    act: (cubit) => cubit.submit(food),
    skip: 1,
    expect: () => [
      const VoiceCommandState(
        status: VoiceCommandStatus.done,
        transcript: food,
        command: VoiceCommand(
          VoiceAction.showTransactions,
          text: food,
          search: 'Swiggy',
        ),
      ),
    ],
  );

  blocTest<VoiceCommandCubit, VoiceCommandState>(
    'falls back to the local rules when the server fails',
    setUp: () => when(
      () => repository.classify(any()),
    ).thenThrow(const ApiFailure(ApiFailureKind.offline)),
    build: () => VoiceCommandCubit(repository),
    act: (cubit) => cubit.submit(food),
    skip: 1,
    expect: () => [
      const VoiceCommandState(
        status: VoiceCommandStatus.done,
        transcript: food,
        command: VoiceCommand(
          VoiceAction.showTransactions,
          text: food,
          category: ExpenseCategory.food,
        ),
      ),
    ],
  );

  blocTest<VoiceCommandCubit, VoiceCommandState>(
    'falls back when the server says unknown, and fails on nonsense',
    setUp: () => when(() => repository.classify(any())).thenAnswer(
      (invocation) async => VoiceCommand(
        VoiceAction.unknown,
        text: invocation.positionalArguments.first as String,
      ),
    ),
    build: () => VoiceCommandCubit(repository),
    act: (cubit) async {
      await cubit.submit('kal swiggy pe 450');
      await cubit.submit('blah blah');
    },
    expect: () => [
      isA<VoiceCommandState>().having(
        (s) => s.status,
        'status',
        VoiceCommandStatus.understanding,
      ),
      isA<VoiceCommandState>().having(
        (s) => s.command?.action,
        'action',
        VoiceAction.addExpense,
      ),
      // Done is busy: a second command is ignored until the sheet closes.
    ],
  );

  blocTest<VoiceCommandCubit, VoiceCommandState>(
    'nonsense ends in failed, which allows another try',
    setUp: () => when(() => repository.classify(any())).thenAnswer(
      (_) async => const VoiceCommand(VoiceAction.unknown, text: 'blah blah'),
    ),
    build: () => VoiceCommandCubit(repository),
    act: (cubit) async {
      await cubit.submit('blah blah');
      await cubit.submit('होम');
    },
    expect: () => [
      isA<VoiceCommandState>().having(
        (s) => s.status,
        'status',
        VoiceCommandStatus.understanding,
      ),
      isA<VoiceCommandState>().having(
        (s) => s.status,
        'status',
        VoiceCommandStatus.failed,
      ),
      isA<VoiceCommandState>().having(
        (s) => s.status,
        'status',
        VoiceCommandStatus.understanding,
      ),
      isA<VoiceCommandState>().having(
        (s) => s.command?.action,
        'action',
        VoiceAction.openHome,
      ),
    ],
  );

  blocTest<VoiceCommandCubit, VoiceCommandState>(
    'listening shows live words; empty text goes back to idle',
    build: () => VoiceCommandCubit(repository),
    act: (cubit) async {
      cubit
        ..listening()
        ..heard('मेरे')
        ..heard('मेरे लेन');
      await cubit.submit('  ');
    },
    expect: () => [
      const VoiceCommandState(status: VoiceCommandStatus.listening),
      const VoiceCommandState(
        status: VoiceCommandStatus.listening,
        transcript: 'मेरे',
      ),
      const VoiceCommandState(
        status: VoiceCommandStatus.listening,
        transcript: 'मेरे लेन',
      ),
      const VoiceCommandState(transcript: 'मेरे लेन'),
    ],
  );
}
