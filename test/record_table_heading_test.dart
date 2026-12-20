import 'package:flutter_test/flutter_test.dart';

import 'package:postpartumrecovery/core/state/app_state.dart';
import 'package:postpartumrecovery/core/widgets/record_table.dart';

/// A heading may be given on two lines to keep a wide table on a phone. The
/// pasted text is one line per row, so the break must not leak into it.
void main() {
  final entries = <LogEntry>[
    LogEntry(date: DateTime(2026, 12, 19), values: const {
      'bleeding': 'light',
      'pain': 3,
      'mood': 7,
      'sleep': 6,
      'pelvic': 3,
    }),
  ];

  test('the pasted text keeps one line per row', () {
    final lines = recordTableLines(
      entries,
      'en',
      shortLabels: const {'pain': ['Pain\nbefore', 'الألم\nقبل']},
    );
    for (final line in lines) {
      expect(line.contains('\n'), isFalse,
          reason: 'a heading line break leaked into the pasted text');
    }
    expect(lines.first.contains('Pain before'), isTrue);
  });
}
