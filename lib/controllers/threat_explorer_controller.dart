import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/analysis_controller.dart';
import 'package:sentinel/controllers/settings_controller.dart';
import 'package:sentinel/models/connection_record.dart';
import 'package:sentinel/models/threat_filter.dart';

/// Filter state of the Threat Explorer. Auto-disposed, so it resets when the
/// user leaves the page.
class ThreatExplorerController extends AutoDisposeNotifier<ThreatFilter> {
  @override
  ThreatFilter build() => const ThreatFilter();

  void toggleClass(String c, bool on) {
    final next = {...state.classes};
    on ? next.add(c) : next.remove(c);
    state = state.copyWith(classes: next, shown: ThreatFilter.pageSize);
  }

  void setProtocol(String? p) => state = state.copyWith(protocol: p);

  void setQuery(String q) =>
      state = state.copyWith(query: q, shown: ThreatFilter.pageSize);

  void showMore() =>
      state = state.copyWith(shown: state.shown + ThreatFilter.pageStep);
}

final threatFilterProvider =
    NotifierProvider.autoDispose<ThreatExplorerController, ThreatFilter>(
        ThreatExplorerController.new);

class ThreatResults {
  const ThreatResults({
    required this.hits,
    required this.visible,
    required this.protocols,
  });

  /// All attacks passing the filters, most confident first.
  final List<ConnectionRecord> hits;

  /// The first `filter.shown` of [hits].
  final List<ConnectionRecord> visible;

  /// Distinct protocols in the dataset (for the dropdown).
  final List<String> protocols;

  bool get hasMore => visible.length < hits.length;
}

final threatResultsProvider = Provider.autoDispose<ThreatResults>((ref) {
  final records = ref.watch(analysisProvider.select((a) => a.records));
  final threshold = ref.watch(thresholdProvider);
  final filter = ref.watch(threatFilterProvider);

  final hits = records.where((r) => filter.accepts(r, threshold)).toList()
    ..sort((x, y) => y.score.compareTo(x.score));
  final protocols = {for (final r in records) r.protocol}.toList()..sort();
  return ThreatResults(
      hits: hits, visible: hits.take(filter.shown).toList(), protocols: protocols);
});
