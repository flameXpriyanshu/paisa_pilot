import 'package:flutter/material.dart';

import '../../../../core/strings.dart';
import '../../../../core/utils/money.dart';
import '../../data/settings_repository.dart';
import 'budget_dialog.dart';
import 'settings_tile.dart';

/// "Monthly budget · ₹20,000 a month". Opens the same dialog Home uses, so
/// the budget is set the same way everywhere.
class BudgetTile extends StatelessWidget {
  const BudgetTile({super.key, required this.settings});

  final SettingsRepository settings;

  @override
  Widget build(BuildContext context) {
    final budget = settings.monthlyBudget;
    return SettingsTile(
      icon: Icons.savings_outlined,
      title: Strings.budgetTitle,
      subtitle: budget == null
          ? Strings.settingsBudgetNotSet
          : Strings.settingsBudgetPerMonth(formatRupees(budget)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => showBudgetDialog(context, settings),
    );
  }
}
