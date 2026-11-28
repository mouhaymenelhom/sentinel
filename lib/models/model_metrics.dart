/// !!! PLACEHOLDER NUMBERS !!!
/// Replace with the confusion matrices produced by YOUR notebook on KDDTest+.
/// The jury requires reported results to come from executed experiments.
/// Positive class = Attack. KDDTest+ binary has 9,711 normal / 12,833 attack.
const metricsArePlaceholders = true;

class ModelMetrics {
  const ModelMetrics(this.name, {required this.tp, required this.fp, required this.fn, required this.tn});
  final String name;
  final int tp, fp, fn, tn;

  int get total => tp + fp + fn + tn;
  double get accuracy => (tp + tn) / total;
  double get precision => tp / (tp + fp);
  double get recall => tp / (tp + fn);
  double get f1 => 2 * precision * recall / (precision + recall);
  double get falsePositiveRate => fp / (fp + tn);

  /// Accuracy, precision, recall, F1 - in [headlineLabels] order.
  List<double> get headline => [accuracy, precision, recall, f1];
  static const headlineLabels = ['Accuracy', 'Precision', 'Recall', 'F1'];
}

const modelMetrics = <ModelMetrics>[
  ModelMetrics('Logistic Regression', tp: 9763, fp: 1291, fn: 3070, tn: 8420),
  ModelMetrics('Random Forest', tp: 8483, fp: 291, fn: 4350, tn: 9420),
  ModelMetrics('XGBoost', tp: 9413, fp: 361, fn: 3420, tn: 9350),
];

/// The model-comparison screen's selection over a set of evaluated models.
class ModelComparison {
  const ModelComparison({required this.models, this.selected = 1});
  final List<ModelMetrics> models;
  final int selected;

  ModelMetrics get current => models[selected];
  double get bestF1 => models.map((m) => m.f1).reduce((a, b) => a > b ? a : b);

  ModelComparison select(int i) => ModelComparison(models: models, selected: i);
}
