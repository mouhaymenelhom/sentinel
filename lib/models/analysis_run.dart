/// Summary of one completed analysis (kept in the History screen).
class AnalysisRun {
  const AnalysisRun(this.at, this.source, this.total, this.byClass);
  final DateTime at;
  final String source;
  final int total;
  final Map<String, int> byClass;

  int get attacks => total - (byClass['Normal'] ?? 0);
}
