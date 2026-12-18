import 'package:flutter/material.dart';

import '../../../../../core/strings.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/app_card.dart';
import '../../../../../core/widgets/section_header.dart';
import '../../../data/expense.dart';
import '../home_formats.dart';
import 'category_donut.dart';
import 'category_legend_row.dart';

/// "Where it went": the category donut and its legend in one card.
///
/// The donut sits beside the legend when the card is wide enough and above
/// it on phones. A slice and its legend row select each other, so touching
/// either shows that category's amount in the donut's middle.
class WhereItWentSection extends StatefulWidget {
  const WhereItWentSection({super.key, required this.summary});

  final MonthSummary summary;

  @override
  State<WhereItWentSection> createState() => _WhereItWentSectionState();
}

class _WhereItWentSectionState extends State<WhereItWentSection> {
  int? _selected;

  /// Below this card width the legend goes under the donut.
  static const _sideBySideWidth = 460.0;

  /// Every category from a current server; an older one only sends the
  /// top 3, which still makes a useful (partial) donut.
  List<CategoryTotal> get _rows => widget.summary.categories.isNotEmpty
      ? widget.summary.categories
      : widget.summary.topCategories;

  @override
  void didUpdateWidget(WhereItWentSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // After a refresh the rows may have changed order or count.
    if (oldWidget.summary != widget.summary) _selected = null;
  }

  void _select(int? index) {
    if (index != _selected) setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final total = widget.summary.total;
    final selected = (_selected ?? -1) < rows.length ? _selected : null;

    final donut = CategoryDonut(
      rows: rows,
      total: total,
      selected: selected,
      onSelected: _select,
    );
    final legend = Column(
      children: [
        for (final (i, row) in rows.indexed)
          CategoryLegendRow(
            row: row,
            percent: percentOf(row.total, total),
            selected: i == selected,
            // Tapping the selected row again clears it.
            onTap: () => _select(i == selected ? null : i),
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: Strings.homeWhereItWent),
        AppCard(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= _sideBySideWidth) {
                return Row(
                  children: [
                    donut,
                    const SizedBox(width: Gap.l),
                    Expanded(child: legend),
                  ],
                );
              }
              return Column(
                children: [
                  donut,
                  const SizedBox(height: Gap.m),
                  legend,
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
