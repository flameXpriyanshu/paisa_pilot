import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/expenses/presentation/add/add_expense_flow.dart';
import '../responsive/responsive.dart';
import '../strings.dart';
import '../theme/app_theme.dart';

/// The navigation around the three tabs. It adapts to the window size:
/// a bottom [NavigationBar] on phones, a [NavigationRail] on tablets, and
/// an extended rail with labels on wide screens, where a bottom bar would
/// waste space and sit far from the content.
///
/// The + button lives here (shown on Home and Transactions) so snackbars,
/// which appear in this outer Scaffold, push it up instead of covering it.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  /// The tabs with a + button: Home (0) and Transactions (1), not Ask.
  bool get _showAdd => navigationShell.currentIndex < 2;

  /// Tapping the current tab again goes back to its first page.
  void _onSelect(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final size = context.windowSize;
    if (size == WindowSize.compact) {
      return Scaffold(
        body: navigationShell,
        floatingActionButton: _showAdd
            ? FloatingActionButton(
                tooltip: Strings.addExpense,
                onPressed: () => openAddExpenseFlow(context),
                child: const Icon(Icons.add),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _onSelect,
          destinations: [
            for (final tab in _tabs)
              NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.selectedIcon),
                label: tab.label,
              ),
          ],
        ),
      );
    }

    final extended = size == WindowSize.expanded;
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: extended,
            // An extended rail shows labels beside the icons instead.
            labelType: extended
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.all,
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onSelect,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: Gap.m),
              // Kept in the layout on Ask (just hidden), so the tabs below
              // don't jump up and down when switching tabs.
              child: Visibility(
                visible: _showAdd,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: _RailAddButton(extended: extended),
              ),
            ),
            destinations: [
              for (final tab in _tabs)
                NavigationRailDestination(
                  icon: Icon(tab.icon),
                  selectedIcon: Icon(tab.selectedIcon),
                  label: Text(tab.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}

/// The + action at the top of the rail: a labelled FAB when the rail is
/// extended, an icon-only FAB otherwise.
class _RailAddButton extends StatelessWidget {
  const _RailAddButton({required this.extended});

  final bool extended;

  @override
  Widget build(BuildContext context) {
    void onPressed() => openAddExpenseFlow(context);
    if (extended) {
      return FloatingActionButton.extended(
        elevation: 0,
        onPressed: onPressed,
        icon: const Icon(Icons.add),
        label: Text(Strings.addExpense),
      );
    }
    return FloatingActionButton(
      elevation: 0,
      tooltip: Strings.addExpense,
      onPressed: onPressed,
      child: const Icon(Icons.add),
    );
  }
}

/// One tab's icons and label, shared by the bar and the rail.
typedef _Tab = ({IconData icon, IconData selectedIcon, String label});

/// A getter, not a constant: the labels follow the app language.
List<_Tab> get _tabs => [
  (
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    label: Strings.tabHome,
  ),
  (
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long,
    label: Strings.tabTransactions,
  ),
  (
    icon: Icons.auto_awesome_outlined,
    selectedIcon: Icons.auto_awesome,
    label: Strings.tabAsk,
  ),
];
