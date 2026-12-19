/// File: nav_web_shortcuts_test.dart
/// Module: pillar_ui / layouts
/// Description: Key maps of `NavShortcuts` on web and on native, using the
///   injectable `isWeb` flag (kIsWeb is const on the Dart VM).
/// Dependencies: pillar_ui (src), flutter_test
/// Assumptions: the modifier defaults to Alt off macOS.
/// Edge Cases: Alt+ArrowLeft / Alt+ArrowRight are the browser's Back and
///   Forward keys, so they must do nothing on web.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/src/layouts/navigation_shortcuts.dart';

Future<List<int>> _pump(
  WidgetTester tester, {
  required bool isWeb,
  int current = 1,
  int count = 3,
  NavigationShortcutModifier? modifier = NavigationShortcutModifier.alt,
}) async {
  final changes = <int>[];
  await tester.pumpWidget(
    MaterialApp(
      home: NavShortcuts(
        enabled: true,
        isWeb: isWeb,
        modifier: modifier,
        currentIndex: current,
        itemCount: count,
        onIndexChanged: changes.add,
        child: const Scaffold(body: SizedBox.expand()),
      ),
    ),
  );
  await tester.pump();
  return changes;
}

Future<void> _altKey(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
  await tester.pump();
}

void main() {
  group('NavShortcuts on web (isWeb: true)', () {
    testWidgets('Alt+] selects the next destination', (tester) async {
      final changes = await _pump(tester, isWeb: true, current: 1);
      await _altKey(tester, LogicalKeyboardKey.bracketRight);
      expect(changes, [2]);
    });

    testWidgets('Alt+[ selects the previous destination', (tester) async {
      final changes = await _pump(tester, isWeb: true, current: 1);
      await _altKey(tester, LogicalKeyboardKey.bracketLeft);
      expect(changes, [0]);
    });

    testWidgets('Alt+] wraps from the last to the first', (tester) async {
      final changes = await _pump(tester, isWeb: true, current: 2);
      await _altKey(tester, LogicalKeyboardKey.bracketRight);
      expect(changes, [0]);
    });

    testWidgets('Alt+ArrowRight and Alt+ArrowLeft do nothing', (tester) async {
      final changes = await _pump(tester, isWeb: true);
      await _altKey(tester, LogicalKeyboardKey.arrowRight);
      await _altKey(tester, LogicalKeyboardKey.arrowLeft);
      expect(changes, isEmpty);
    });

    testWidgets('Alt+digit still jumps to a destination', (tester) async {
      final changes = await _pump(tester, isWeb: true);
      await _altKey(tester, LogicalKeyboardKey.digit3);
      expect(changes, [2]);
    });
  });

  group('NavShortcuts on native (isWeb: false)', () {
    testWidgets('Alt+ArrowRight selects the next destination', (tester) async {
      final changes = await _pump(tester, isWeb: false, current: 0);
      await _altKey(tester, LogicalKeyboardKey.arrowRight);
      expect(changes, [1]);
    });

    testWidgets('Alt+ArrowLeft wraps from the first to the last', (
      tester,
    ) async {
      final changes = await _pump(tester, isWeb: false, current: 0);
      await _altKey(tester, LogicalKeyboardKey.arrowLeft);
      expect(changes, [2]);
    });

    testWidgets('Alt+] and Alt+[ do nothing', (tester) async {
      final changes = await _pump(tester, isWeb: false);
      await _altKey(tester, LogicalKeyboardKey.bracketRight);
      await _altKey(tester, LogicalKeyboardKey.bracketLeft);
      expect(changes, isEmpty);
    });

    testWidgets('Ctrl+Tab selects the next destination', (tester) async {
      final changes = await _pump(tester, isWeb: false, current: 0);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(changes, [1]);
    });
  });

  group('default shortcut modifier', () {
    test('is Control on macOS', () {
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expect(
        defaultNavigationShortcutModifier(),
        NavigationShortcutModifier.control,
      );
    });

    test('is Alt on every other platform', () {
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      for (final p in TargetPlatform.values.where(
        (p) => p != TargetPlatform.macOS,
      )) {
        debugDefaultTargetPlatformOverride = p;
        expect(
          defaultNavigationShortcutModifier(),
          NavigationShortcutModifier.alt,
          reason: '$p',
        );
      }
    });

    testWidgets('null modifier on macOS jumps with Control+digit only', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final changes = await _pump(tester, isWeb: false, modifier: null);
      await _altKey(tester, LogicalKeyboardKey.digit2);
      expect(changes, isEmpty);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(changes, [1]);
    });
  });
}
