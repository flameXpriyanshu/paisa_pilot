import 'package:flutter/material.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/money.dart';
import '../../data/settings_repository.dart';

/// Largest monthly budget we accept: ₹1 crore.
const maxBudgetRupees = 10000000.0;

/// Asks for a monthly budget and saves it. Used by Home ("Set a budget") and
/// Settings, so both behave the same.
Future<void> showBudgetDialog(
  BuildContext context,
  SettingsRepository settings,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _BudgetDialog(settings: settings),
  );
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({required this.settings});

  final SettingsRepository settings;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final _controller = TextEditingController(
    text: switch (widget.settings.monthlyBudget) {
      final budget? => rupeesToInputText(budget),
      null => '',
    },
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = parseRupees(_controller.text);
    if (value == null || value < minAmountRupees || value > maxBudgetRupees) {
      setState(() => _error = Strings.budgetInvalid);
      return;
    }
    await widget.settings.setMonthlyBudget(value);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _remove() async {
    await widget.settings.setMonthlyBudget(null);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(Strings.budgetTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(Strings.budgetHelp, style: context.text.bodyMedium),
          const SizedBox(height: Gap.m),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: context.text.headlineSmall,
            decoration: InputDecoration(
              prefixText: '₹ ',
              hintText: '20000',
              errorText: _error,
            ),
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      actions: [
        if (widget.settings.monthlyBudget != null)
          TextButton(onPressed: _remove, child: Text(Strings.budgetRemove)),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(Strings.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: _save,
          child: Text(Strings.save),
        ),
      ],
    );
  }
}
