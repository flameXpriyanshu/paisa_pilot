import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/voice_input_button.dart';
import '../transactions_cubit.dart';
import '../transactions_state.dart';

/// Rounded search box. The cubit debounces the typing, so this widget just
/// forwards every change. It owns its controller so the clear button can
/// appear and disappear without rebuilding the whole screen.
class TransactionsSearchField extends StatefulWidget {
  const TransactionsSearchField({super.key});

  @override
  State<TransactionsSearchField> createState() =>
      _TransactionsSearchFieldState();
}

class _TransactionsSearchFieldState extends State<TransactionsSearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    context.read<TransactionsCubit>().search(text);
    setState(() {}); // show or hide the clear button
  }

  void _clear() {
    _controller.clear();
    _onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final pill = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Corners.pill),
      borderSide: BorderSide(color: context.colors.outlineVariant),
    );
    // A search set from outside (the voice assistant: "show Swiggy
    // transactions") shows up in the box. The user's own typing never
    // differs from the query it produced, so it is left alone.
    return BlocListener<TransactionsCubit, TransactionsState>(
      listenWhen: (previous, current) =>
          previous.query != current.query &&
          current.query != _controller.text.trim(),
      listener: (context, state) => setState(() {
        _controller.value = TextEditingValue(
          text: state.query,
          selection: TextSelection.collapsed(offset: state.query.length),
        );
      }),
      child: _field(context, pill),
    );
  }

  Widget _field(BuildContext context, OutlineInputBorder pill) {
    return TextField(
      controller: _controller,
      onChanged: _onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: Strings.searchHint,
        prefixIcon: const Icon(Icons.search_rounded),
        // Pill shape tells the user "this filters", unlike the square form
        // inputs on Confirm.
        border: pill,
        enabledBorder: pill,
        focusedBorder: pill.copyWith(
          borderSide: BorderSide(color: context.colors.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: Gap.sm),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_controller.text.isNotEmpty)
              IconButton(
                tooltip: Strings.clearSearch,
                icon: const Icon(Icons.close_rounded),
                onPressed: _clear,
              ),
            // Typing into the controller doesn't fire onChanged, so the
            // spoken words are searched once the user stops talking.
            VoiceInputButton(controller: _controller, onFinal: _onChanged),
          ],
        ),
      ),
    );
  }
}
