import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../add_expense_cubit.dart';
import '../add_expense_state.dart';
import 'add_option_tile.dart';
import 'ai_sentence_card.dart';
import 'filling_in_details.dart';
import 'receipt_source_sheet.dart';

/// Bottom sheet with three ways to add: type a sentence, scan a receipt, or
/// enter manually. Pops with `true` once the form is ready, and the caller
/// then opens Confirm (see add_expense_flow.dart).
class AddSheet extends StatefulWidget {
  const AddSheet({super.key, this.initialText});

  /// A sentence to send to the AI straight away (from the voice assistant).
  final String? initialText;

  @override
  State<AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<AddSheet> {
  // Lives here, not in the card, so the typed text survives the switch to
  // "Filling in details…" and back when the AI call fails.
  final _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    final sentence = widget.initialText?.trim() ?? '';
    if (sentence.isNotEmpty) {
      // Kept in the field too, so it is still there if the AI call fails.
      _text.text = sentence;
      context.read<AddExpenseCubit>().extractFromText(sentence);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() => context.read<AddExpenseCubit>().extractFromText(_text.text);

  Future<void> _scanReceipt() async {
    final source = await ReceiptSourceSheet.show(context);
    if (source == null) return;

    // Smaller images read just as well and are faster for ML Kit.
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2000,
      imageQuality: 85,
    );
    if (file == null || !mounted) return;
    await context.read<AddExpenseCubit>().extractFromImage(file.path);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return BlocConsumer<AddExpenseCubit, AddExpenseState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == AddExpenseStatus.ready,
      listener: (context, _) => Navigator.of(context).pop(true),
      builder: (context, state) => Padding(
        padding: EdgeInsets.fromLTRB(Gap.m, 0, Gap.m, Gap.l + bottomInset),
        child: AnimatedSize(
          duration: Motion.medium,
          curve: Motion.curve,
          child: state.status == AddExpenseStatus.extracting
              ? const FillingInDetails()
              : _Choices(
                  controller: _text,
                  errorText: state.status == AddExpenseStatus.failure
                      ? state.message
                      : null,
                  onSend: _send,
                  onScan: _scanReceipt,
                  onManual: context.read<AddExpenseCubit>().startManual,
                ),
        ),
      ),
    );
  }
}

/// Title plus the three option tiles, AI options first because they are
/// the fastest way in.
class _Choices extends StatelessWidget {
  const _Choices({
    required this.controller,
    required this.errorText,
    required this.onSend,
    required this.onScan,
    required this.onManual,
  });

  final TextEditingController controller;
  final String? errorText;
  final VoidCallback onSend;
  final VoidCallback onScan;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(Strings.addExpense, style: context.text.titleLarge),
          const SizedBox(height: Gap.m),
          AiSentenceCard(
            controller: controller,
            errorText: errorText,
            onSend: onSend,
          ),
          const SizedBox(height: Gap.sm),
          AddOptionTile(
            icon: Icons.document_scanner_outlined,
            title: Strings.scanReceipt,
            subtitle: Strings.scanReceiptHint,
            usesAi: true,
            onTap: onScan,
          ),
          const SizedBox(height: Gap.sm),
          AddOptionTile(
            icon: Icons.edit_note_rounded,
            title: Strings.enterManually,
            subtitle: Strings.enterManuallyHint,
            onTap: onManual,
          ),
        ],
      ),
    );
  }
}
