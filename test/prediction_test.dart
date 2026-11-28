import 'package:flutter_test/flutter_test.dart';

import 'package:sentinel/services/csv_service.dart';
import 'package:sentinel/services/prediction_service.dart';
import 'package:sentinel/services/sample_data_service.dart';

void main() {
  test('sample rows follow the NSL-KDD schema and classify', () async {
    final rows = sampleRows(count: 120);
    expect(rows.every((r) => r.length >= 41), isTrue);
    final recs = await RuleBasedPredictionService().predict(rows);
    expect(recs.length, 120);
    expect(recs.any((r) => r.isAttack), isTrue);
    expect(recs.any((r) => !r.isAttack), isTrue);
  });

  test('parseCsv rejects rows with too few columns', () {
    expect(() => parseCsv('1,2,3'), throwsA(isA<ParseException>()));
  });

  test('recordsToCsv writes a header and one line per record', () async {
    final recs =
        await RuleBasedPredictionService().predict(sampleRows(count: 5));
    final lines = recordsToCsv(recs).trim().split('\n');
    expect(lines.length, 6);
    expect(lines.first, startsWith('id,protocol,service'));
  });
}
