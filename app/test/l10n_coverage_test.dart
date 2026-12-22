import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('English and Hindi ARB files have 100% key parity', () {
    final enJson =
        jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync())
            as Map<String, dynamic>;
    final hiJson =
        jsonDecode(File('lib/l10n/app_hi.arb').readAsStringSync())
            as Map<String, dynamic>;

    final enKeys = enJson.keys.where((String k) => !k.startsWith('@')).toSet();
    final hiKeys = hiJson.keys.where((String k) => !k.startsWith('@')).toSet();

    expect(
      hiKeys,
      equals(enKeys),
      reason: 'Every English ARB key must have a matching Hindi ARB key.',
    );
  });

  test('localized core shell and archived screens avoid hardcoded Text()', () {
    const files = <String>[
      'lib/core/widgets/app_shell.dart',
      'lib/features/onboarding/presentation/onboarding_screen.dart',
      'lib/features/habits/presentation/archived_habits_screen.dart',
    ];
    final hardcodedPattern = RegExp(r"""Text\(\s*['"][A-Za-z][^'"]*['"]""");

    for (final path in files) {
      final content = File(path).readAsStringSync();
      final matches = hardcodedPattern.allMatches(content).toList();
      expect(matches, isEmpty, reason: 'Found hardcoded Text literal in $path');
    }
  });
}
