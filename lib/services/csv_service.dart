import 'package:sentinel/models/connection_record.dart';
import 'package:sentinel/models/nsl_kdd.dart';

class ParseException implements Exception {
  ParseException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Parses a headerless (or headed) NSL-KDD CSV into rows of cells and
/// validates the schema (>= 41 columns).
List<List<String>> parseCsv(String text) {
  final rows = <List<String>>[];
  for (final line in text.split(RegExp(r'\r?\n'))) {
    final t = line.trim();
    if (t.isEmpty) continue;
    final cells = t.split(',').map((c) => c.trim()).toList();
    if (rows.isEmpty && cells.first.toLowerCase() == 'duration') continue;
    rows.add(cells);
  }
  if (rows.isEmpty) throw ParseException('The file contains no records.');
  for (var i = 0; i < rows.length; i++) {
    if (rows[i].length < minNslKddColumns) {
      throw ParseException(
          'Line ${i + 1} has ${rows[i].length} columns; the NSL-KDD schema needs at least $minNslKddColumns.');
    }
  }
  return rows;
}

String recordsToCsv(List<ConnectionRecord> records) {
  final b = StringBuffer(
      'id,protocol,service,flag,src_bytes,dst_bytes,predicted,confidence,actual\n');
  for (final r in records) {
    b.writeln([
      r.id, r.protocol, r.service, r.flag, r.srcBytes, r.dstBytes, r.predicted,
      r.score.toStringAsFixed(3), r.actual ?? '',
    ].join(','));
  }
  return b.toString();
}
