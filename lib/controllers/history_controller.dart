import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/models/analysis_run.dart';

/// Every analysis run this session, newest first. In memory only.
class HistoryController extends Notifier<List<AnalysisRun>> {
  @override
  List<AnalysisRun> build() => const [];

  void add(AnalysisRun r) => state = [r, ...state];
  void clear() => state = const [];
}

final historyProvider =
    NotifierProvider<HistoryController, List<AnalysisRun>>(HistoryController.new);
