import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A date a person reads goes through the app's formatter. latDate is the
/// machine form ("2026-12-18") and belongs in keys, filenames and exports, not
/// in a row someone scrolls.
void main() {
  test('no screen prints the machine date form', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        if (line.contains('latDate(') && !f.path.endsWith('digits.dart')) {
          offenders.add('${f.path}:${i + 1}  ${line.trim()}');
        }
      }
    }
    expect(offenders, isEmpty,
        reason: 'use readableDate/shortDate for text a person reads:\n'
            '${offenders.join('\n')}');
  });
}
