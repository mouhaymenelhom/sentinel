import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/models/model_metrics.dart';

/// Which model's confusion matrix is selected. Auto-disposed (resets on leave).
class ModelPerformanceController extends AutoDisposeNotifier<ModelComparison> {
  @override
  ModelComparison build() => const ModelComparison(models: modelMetrics);

  void select(int index) => state = state.select(index);
}

final modelPerformanceProvider =
    NotifierProvider.autoDispose<ModelPerformanceController, ModelComparison>(
        ModelPerformanceController.new);
