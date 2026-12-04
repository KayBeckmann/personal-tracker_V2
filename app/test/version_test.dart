import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_tracker/version.dart';

void main() {
  test('appVersion passt zur Version in pubspec.yaml', () {
    final zeile = File('pubspec.yaml').readAsLinesSync().firstWhere((z) => z.startsWith('version:'));
    expect(zeile.split(':').last.trim().split('+').first, appVersion);
  });
}
