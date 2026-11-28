import 'package:flutter/material.dart';

/// Equal-height grid: every row is as tall as its tallest card, so cards with
/// different amounts of content still line up (a plain Wrap does not).
Widget buildEqualGrid({
  required List<Widget> children,
  required int cols,
  required double gap,
  bool spanLastIfOdd = false,
}) {
  if (children.isEmpty) return const SizedBox.shrink();
  final rows = <Widget>[];
  for (var i = 0; i < children.length; i += cols) {
    final end = (i + cols).clamp(0, children.length);
    final slice = children.sublist(i, end);
    final lonely = slice.length < cols && spanLastIfOdd && cols == 2;
    rows.add(IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var j = 0; j < (lonely ? slice.length : cols); j++) ...[
          if (j > 0) SizedBox(width: gap),
          Expanded(child: j < slice.length ? slice[j] : const SizedBox.shrink()),
        ],
      ]),
    ));
  }
  return Column(children: [
    for (var r = 0; r < rows.length; r++) ...[
      if (r > 0) SizedBox(height: gap),
      rows[r],
    ],
  ]);
}

/// Column count chosen from the available width; rows share equal heights.
class AdaptiveGrid extends StatelessWidget {
  const AdaptiveGrid({
    super.key,
    required this.children,
    required this.columnsFor,
    this.gap = 12,
    this.spanLastIfOdd = false,
  });

  final List<Widget> children;
  final int Function(double width) columnsFor;
  final double gap;
  final bool spanLastIfOdd;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      return buildEqualGrid(
        children: children,
        cols: columnsFor(c.maxWidth).clamp(1, 12),
        gap: gap,
        spanLastIfOdd: spanLastIfOdd,
      );
    });
  }
}
