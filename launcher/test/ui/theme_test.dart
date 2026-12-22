import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_launcher/ui/theme.dart';

void main() {
  test('на Windows плотность не сжимает элементы', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    expect(buildTheme().visualDensity, VisualDensity.standard);
  });
}
