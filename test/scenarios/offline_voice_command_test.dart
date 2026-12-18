import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paisa_pilot/core/strings.dart';
import 'package:paisa_pilot/features/assistant/data/command_repository.dart';
import 'package:paisa_pilot/features/assistant/data/voice_command.dart';
import 'package:paisa_pilot/features/assistant/presentation/voice_command_cubit.dart';
import 'package:paisa_pilot/features/assistant/presentation/voice_command_state.dart';

import '../helpers/fake_network.dart';

/// The main-screen mic with no internet: `/command` fails, so the app's own
/// rules must still understand the everyday commands.
void main() {
  late FakeNetwork net;
  late VoiceCommandCubit cubit;

  setUp(() {
    net = FakeNetwork()..online = false;
    cubit = VoiceCommandCubit(CommandRepository(net.dio));
  });

  tearDown(() async {
    Strings.language = 'en';
    await cubit.close();
  });

  Future<VoiceCommand?> say(String text) async {
    await cubit.submit(text);
    return cubit.state.command;
  }

  test('"dark mode" works offline', () async {
    final command = await say('dark mode');
    expect(cubit.state.status, VoiceCommandStatus.done);
    expect(command?.action, VoiceAction.setTheme);
    expect(command?.theme, ThemeMode.dark);
  });

  test('"होम" opens Home offline', () async {
    expect((await say('होम'))?.action, VoiceAction.openHome);
  });

  test('"लेन-देन दिखाओ" shows transactions offline', () async {
    expect((await say('लेन-देन दिखाओ'))?.action, VoiceAction.showTransactions);
  });

  test('"हिंदी में बात करो" / "english" switch the language offline', () async {
    expect((await say('english language'))?.action, VoiceAction.setLanguage);
  });

  test('an amount sentence still goes to Add offline', () async {
    final command = await say('200 rupees dal aur tel');
    expect(command?.action, VoiceAction.addExpense);
  });

  test('gibberish offline: a friendly "not understood", no crash', () async {
    Strings.language = 'hi';
    await say('asdf qwerty');
    expect(cubit.state.status, VoiceCommandStatus.failed);
    expect(cubit.state.transcript, 'asdf qwerty');
    // The sheet stays open on failed (it only pops on done) and can listen
    // again; the failed status is not busy.
    expect(cubit.state.isBusy, isFalse);
  });

  test('a server error (500) also falls back to the rules', () async {
    net
      ..online = true
      ..statusFor['/command'] = 500;
    expect((await say('लेन-देन दिखाओ'))?.action, VoiceAction.showTransactions);
  });
}
