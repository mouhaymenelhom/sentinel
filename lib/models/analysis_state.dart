import 'package:sentinel/models/connection_record.dart';

/// Normal / Attack / All filter used by the results table.
enum ResultFilter {
  all('All'),
  normal('Normal'),
  attack('Attack');

  const ResultFilter(this.label);
  final String label;
}

/// What the Network Analysis screen shows: the loaded dataset and its
/// classification, plus the statistics derived from it.
class AnalysisState {
  const AnalysisState({
    this.fileName,
    this.records = const [],
    this.loading = false,
    this.error,
  });
  final String? fileName;
  final List<ConnectionRecord> records;
  final bool loading;
  final String? error;

  bool get hasData => records.isNotEmpty;

  int get total => records.length;
  int get attackCount => records.where((r) => r.isAttack).length;
  int get normalCount => total - attackCount;
  double get attackRate => total == 0 ? 0 : attackCount / total;
  Map<String, int> get classCounts => countByClass(records);

  /// Share of labelled rows where the Normal/Attack call matches the file's
  /// label, or null when the file carries no labels.
  double? get labelAgreement {
    final labelled = records.where((r) => r.actual != null).toList();
    if (labelled.isEmpty) return null;
    return labelled.where((r) => !r.disagreesWithLabel).length / labelled.length;
  }

  List<ConnectionRecord> recordsFor(ResultFilter f) => switch (f) {
        ResultFilter.normal => records.where((r) => !r.isAttack).toList(),
        ResultFilter.attack => records.where((r) => r.isAttack).toList(),
        ResultFilter.all => records,
      };
}

/// View state of the Network Analysis results table.
class ResultsTableState {
  const ResultsTableState({this.filter = ResultFilter.all, this.shown = pageSize});

  static const pageSize = 25;
  static const pageStep = 50;

  final ResultFilter filter;

  /// How many rows are currently revealed ("Show 50 more").
  final int shown;

  ResultsTableState copyWith({ResultFilter? filter, int? shown}) =>
      ResultsTableState(filter: filter ?? this.filter, shown: shown ?? this.shown);
}

/// The slice of results the table renders.
class ResultsPage {
  const ResultsPage({required this.rows, required this.matching});
  final List<ConnectionRecord> rows;

  /// Rows matching the filter, across all pages.
  final int matching;

  bool get hasMore => rows.length < matching;
}
