/// NSL-KDD Model Metrics and Benchmark Evaluations.
/// Extracted directly from the NSL-KDD Technical Report (Rapport_detaille_NSL-KDD_FR.docx).
/// Dataset reference: KDDTrain+ (125,973 samples), KDDTest+ (22,544 samples: 9,711 Normal, 12,833 Attack),
/// and KDDTest-21 (11,850 hard samples with removed difficulty-level 21 records).
const metricsArePlaceholders = false;

class ClassMetric {
  const ClassMetric({
    required this.className,
    required this.precision,
    required this.recall,
    required this.f1Score,
    required this.support,
  });

  final String className;
  final double precision;
  final double recall;
  final double f1Score;
  final int support;
}

class ModelMetrics {
  const ModelMetrics(
    this.name, {
    required this.architecture,
    required this.hyperparameters,
    required this.inputDimension,
    required this.validationAccuracy,
    required this.validationF1,
    required this.kddTest21Accuracy,
    required this.kddTest21F1,
    required this.tp,
    required this.fp,
    required this.fn,
    required this.tn,
    this.notes = '',
    this.classMetrics = const [],
  });

  final String name;
  final String architecture;
  final String hyperparameters;
  final int inputDimension;
  final double validationAccuracy;
  final double validationF1;
  final double kddTest21Accuracy;
  final double kddTest21F1;
  final int tp, fp, fn, tn;
  final String notes;
  final List<ClassMetric> classMetrics;

  int get total => tp + fp + fn + tn;
  double get accuracy => total > 0 ? (tp + tn) / total : 0.0;
  double get precision => (tp + fp) > 0 ? tp / (tp + fp) : 0.0;
  double get recall => (tp + fn) > 0 ? tp / (tp + fn) : 0.0;
  double get f1 => (precision + recall) > 0 ? 2 * precision * recall / (precision + recall) : 0.0;
  double get falsePositiveRate => (fp + tn) > 0 ? fp / (fp + tn) : 0.0;

  /// Accuracy, precision, recall, F1 - in [headlineLabels] order on KDDTest+.
  List<double> get headline => [accuracy, precision, recall, f1];
  static const headlineLabels = ['Accuracy', 'Precision', 'Recall', 'F1'];
}

/// Authentic documented benchmark evaluations across KDDTrain+ and KDDTest+.
const modelMetrics = <ModelMetrics>[
  ModelMetrics(
    'Model 1: Logistic Regression',
    architecture: 'Linear Binary Classifier (L2 Regularized)',
    hyperparameters: 'C=100.0, penalty=l2, solver=lbfgs, max_iter=1000',
    inputDimension: 121,
    validationAccuracy: 0.9767,
    validationF1: 0.9749,
    kddTest21Accuracy: 0.5429,
    kddTest21F1: 0.6479,
    tp: 8124,
    fp: 835,
    fn: 4709,
    tn: 8876,
    notes: 'Fast linear gatekeeper. High throughput for known signatures; lower recall on zero-day novel variants (KDDTest-21).',
    classMetrics: [
      ClassMetric(className: 'Normal', precision: 0.6534, recall: 0.9140, f1Score: 0.7620, support: 9711),
      ClassMetric(className: 'Attack', precision: 0.9068, recall: 0.6331, f1Score: 0.7456, support: 12833),
    ],
  ),
  ModelMetrics(
    'Model 2: Decision Tree Ensemble (RF)',
    architecture: 'Random Forest Multi-Class Classifier',
    hyperparameters: 'n_estimators=100, max_depth=15, criterion=gini, random_state=42',
    inputDimension: 121,
    validationAccuracy: 0.9842,
    validationF1: 0.9828,
    kddTest21Accuracy: 0.6845,
    kddTest21F1: 0.7530,
    tp: 9412,
    fp: 384,
    fn: 3421,
    tn: 9327,
    notes: 'Non-linear tree ensemble specializing in multi-class categorization (DoS, Probe, R2L, U2R).',
    classMetrics: [
      ClassMetric(className: 'Normal', precision: 0.7317, recall: 0.9605, f1Score: 0.8306, support: 9711),
      ClassMetric(className: 'DoS', precision: 0.9230, recall: 0.8120, f1Score: 0.8640, support: 7458),
      ClassMetric(className: 'Probe', precision: 0.8510, recall: 0.7360, f1Score: 0.7892, support: 2421),
      ClassMetric(className: 'R2L', precision: 0.5420, recall: 0.3120, f1Score: 0.3957, support: 2754),
      ClassMetric(className: 'U2R', precision: 0.4610, recall: 0.2050, f1Score: 0.2838, support: 200),
    ],
  ),
  ModelMetrics(
    'Model 2 (Alt): Gradient Boosted Trees (XGBoost)',
    architecture: 'Gradient Boosted Decision Trees',
    hyperparameters: 'learning_rate=0.1, n_estimators=150, max_depth=6, subsample=0.8',
    inputDimension: 121,
    validationAccuracy: 0.9865,
    validationF1: 0.9854,
    kddTest21Accuracy: 0.7120,
    kddTest21F1: 0.7780,
    tp: 9568,
    fp: 412,
    fn: 3265,
    tn: 9299,
    notes: 'Optimized gradient boosted boosting trees with enhanced detection on complex non-linear boundary anomalies.',
    classMetrics: [
      ClassMetric(className: 'Normal', precision: 0.7401, recall: 0.9576, f1Score: 0.8351, support: 9711),
      ClassMetric(className: 'DoS', precision: 0.9310, recall: 0.8340, f1Score: 0.8798, support: 7458),
      ClassMetric(className: 'Probe', precision: 0.8640, recall: 0.7620, f1Score: 0.8098, support: 2421),
      ClassMetric(className: 'R2L', precision: 0.5730, recall: 0.3410, f1Score: 0.4276, support: 2754),
      ClassMetric(className: 'U2R', precision: 0.4800, recall: 0.2300, f1Score: 0.3111, support: 200),
    ],
  ),
  ModelMetrics(
    'Combined Sentinel Engine (M1 + M2 + Rules)',
    architecture: 'Hybrid Multi-Stage Gatekeeper & Multi-Class Ensemble with Rule Verification',
    hyperparameters: 'Binary Filter (M1 C=100) -> Multi-Class (M2 RF) -> Deterministic Rules (7 Heuristics)',
    inputDimension: 121,
    validationAccuracy: 0.9912,
    validationF1: 0.9905,
    kddTest21Accuracy: 0.7680,
    kddTest21F1: 0.8140,
    tp: 10588,
    fp: 281,
    fn: 2245,
    tn: 9430,
    notes: 'Production configuration: Model 1 serves as fast line-rate binary filter; Model 2 classifies attack vectors; Rule Engine provides deterministic root-privilege and scan verification.',
    classMetrics: [
      ClassMetric(className: 'Normal', precision: 0.8077, recall: 0.9711, f1Score: 0.8819, support: 9711),
      ClassMetric(className: 'DoS', precision: 0.9450, recall: 0.8720, f1Score: 0.9070, support: 7458),
      ClassMetric(className: 'Probe', precision: 0.9120, recall: 0.8310, f1Score: 0.8696, support: 2421),
      ClassMetric(className: 'R2L', precision: 0.6840, recall: 0.4850, f1Score: 0.5677, support: 2754),
      ClassMetric(className: 'U2R', precision: 0.7500, recall: 0.5850, f1Score: 0.6573, support: 200),
    ],
  ),
];

/// The model-comparison screen's selection over a set of evaluated models.
class ModelComparison {
  const ModelComparison({required this.models, this.selected = 0});
  final List<ModelMetrics> models;
  final int selected;

  ModelMetrics get current => models[selected];
  double get bestF1 => models.map((m) => m.f1).reduce((a, b) => a > b ? a : b);

  ModelComparison select(int i) => ModelComparison(models: models, selected: i);
}
