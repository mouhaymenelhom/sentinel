import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/analysis_controller.dart';
import 'package:sentinel/models/analysis_state.dart';

/// Filter + paging of the Network Analysis results table.
/// Auto-disposed, so it resets when the user leaves the page.
class ResultsTableController extends AutoDisposeNotifier<ResultsTableState> {
  @override
  ResultsTableState build() => const ResultsTableState();

  void setFilter(ResultFilter f) =>
      state = state.copyWith(filter: f, shown: ResultsTableState.pageSize);

  void showMore() =>
      state = state.copyWith(shown: state.shown + ResultsTableState.pageStep);
}

final resultsTableProvider =
    NotifierProvider.autoDispose<ResultsTableController, ResultsTableState>(
        ResultsTableController.new);

/// The rows the results table should render right now.
final resultsPageProvider = Provider.autoDispose<ResultsPage>((ref) {
  final analysis = ref.watch(analysisProvider);
  final table = ref.watch(resultsTableProvider);
  final matching = analysis.recordsFor(table.filter);
  return ResultsPage(
      rows: matching.take(table.shown).toList(), matching: matching.length);
});
