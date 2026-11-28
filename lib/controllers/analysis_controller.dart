import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/history_controller.dart';
import 'package:sentinel/models/analysis_run.dart';
import 'package:sentinel/models/analysis_state.dart';
import 'package:sentinel/models/connection_record.dart';
import 'package:sentinel/services/csv_service.dart';
import 'package:sentinel/services/prediction_service.dart';
import 'package:sentinel/services/sample_data_service.dart';

/// Swap this provider's implementation to call a FastAPI backend.
final predictionServiceProvider =
    Provider<PredictionService>((_) => RuleBasedPredictionService());

/// Loads a dataset, classifies it through the [PredictionService], and
/// records the run in the history.
class AnalysisController extends Notifier<AnalysisState> {
  @override
  AnalysisState build() => const AnalysisState();

  Future<void> loadSample() =>
      _run('sample_nsl_kdd (generated)', () async => sampleRows());

  Future<void> loadCsv(String name, String text) =>
      _run(name, () async => parseCsv(text));

  /// Same as [loadCsv] for raw file bytes (e.g. from a file picker).
  Future<void> loadCsvBytes(String name, List<int> bytes) =>
      loadCsv(name, utf8.decode(bytes, allowMalformed: true));

  void clear() => state = const AnalysisState();

  /// The current results as CSV text.
  String exportCsv() => recordsToCsv(state.records);

  Future<void> _run(
      String name, Future<List<List<String>>> Function() rows) async {
    state = AnalysisState(loading: true, fileName: name);
    try {
      final data = await rows();
      final recs = await ref.read(predictionServiceProvider).predict(data);
      state = AnalysisState(fileName: name, records: recs);
      ref.read(historyProvider.notifier).add(
          AnalysisRun(DateTime.now(), name, recs.length, countByClass(recs)));
    } on ParseException catch (e) {
      state = AnalysisState(error: e.message);
    } catch (e) {
      state = AnalysisState(error: 'Unexpected error: $e');
    }
  }
}

final analysisProvider =
    NotifierProvider<AnalysisController, AnalysisState>(AnalysisController.new);
