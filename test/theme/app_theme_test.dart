import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revisacar/theme/app_theme.dart';

void main() {
  group('appTheme', () {
    testWidgets('kCardRadius e kInputRadius têm os valores esperados',
      (WidgetTester tester) async {
      expect(kCardRadius, 20.0);
      expect(kInputRadius, 14.0);
    });

    testWidgets('tema claro usa a paleta esperada',
      (WidgetTester tester) async {
      expect(appThemeLight.colorScheme.primary, const Color(0xFF0B5566));
      expect(appThemeLight.colorScheme.surface, const Color(0xFFFFFFFF));
      expect(appThemeLight.colorScheme.error, const Color(0xFFB3261C));
      expect(appThemeLight.scaffoldBackgroundColor, const Color(0xFFEDF1F2));
    });

    testWidgets('tema escuro usa a paleta esperada',
      (WidgetTester tester) async {
      expect(appThemeDark.colorScheme.primary, const Color(0xFF76C8D8));
      expect(appThemeDark.colorScheme.surface, const Color(0xFF17252B));
      expect(appThemeDark.colorScheme.error, const Color(0xFFFF9E94));
      expect(appThemeDark.scaffoldBackgroundColor, const Color(0xFF0C1619));
    });
  });
}
