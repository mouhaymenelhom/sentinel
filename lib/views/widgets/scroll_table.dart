import 'package:flutter/material.dart';

import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';

/// Themed DataTable that scrolls horizontally instead of overflowing.
class ScrollTable extends StatelessWidget {
  const ScrollTable({
    super.key,
    required this.columns,
    required this.rows,
    this.onTapRow,
    this.numeric = const {},
  });

  final List<String> columns;
  final List<List<Widget>> rows;
  final void Function(int index)? onTapRow;
  final Set<int> numeric;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: c.maxWidth),
          child: DataTable(
            showCheckboxColumn: false,
            headingRowHeight: 38,
            dataRowMinHeight: 42,
            dataRowMaxHeight: 52,
            columnSpacing: 22,
            horizontalMargin: 10,
            dividerThickness: 1,
            columns: [
              for (var i = 0; i < columns.length; i++)
                DataColumn(
                  numeric: numeric.contains(i),
                  label: Text(columns[i].toUpperCase(),
                      style: mono(
                          size: 10.5,
                          spacing: 0.6,
                          weight: FontWeight.w700,
                          color: AppColors.textSecondary)),
                ),
            ],
            rows: [
              for (var i = 0; i < rows.length; i++)
                DataRow(
                  onSelectChanged:
                      onTapRow == null ? null : (_) => onTapRow!(i),
                  cells: [for (final w in rows[i]) DataCell(w)],
                ),
            ],
          ),
        ),
      );
    });
  }
}

/// Small centred empty / info state used on data pages.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });
  final IconData icon;
  final String title, message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 38, color: AppColors.primary),
            const SizedBox(height: 14),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, height: 1.4)),
            if (action != null) ...[const SizedBox(height: 18), action!],
          ]),
        ),
      ),
    );
  }
}

/// Amber notice bar ("demo engine", "placeholder data" ...).
class NoticeBar extends StatelessWidget {
  const NoticeBar(this.text, {super.key, this.color = AppColors.warning});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline, size: 16, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text,
              style: const TextStyle(fontSize: 12.5, height: 1.4)),
        ),
      ]),
    );
  }
}
