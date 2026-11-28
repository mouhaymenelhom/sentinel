import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sentinel/main.dart';

void main() {
  testWidgets('SENTINEL app builds', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SentinelApp()));
    await tester.pump();
  });
}
