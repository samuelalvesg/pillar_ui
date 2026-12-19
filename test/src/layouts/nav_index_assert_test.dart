/// File: nav_index_assert_test.dart
/// Module: pillar_ui / layouts
/// Description: `AdaptiveNavigationScaffold` asserts that `currentIndex` is a
///   valid index of a non-empty `items` list.
/// Dependencies: pillar_ui, flutter_test
/// Assumptions: tests run in debug mode, where asserts are enabled.
/// Edge Cases: negative index, index equal to `items.length`, and the last
///   valid index.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

const _items = [
  AdaptiveNavigationItem(
    icon: Icons.home,
    label: 'Home',
    screen: Text('home screen'),
  ),
  AdaptiveNavigationItem(
    icon: Icons.settings,
    label: 'Settings',
    screen: Text('settings screen'),
  ),
];

AdaptiveNavigationScaffold _build(int index) => AdaptiveNavigationScaffold(
  items: _items,
  currentIndex: index,
  onIndexChanged: (_) {},
  title: 'Index',
);

void main() {
  group('AdaptiveNavigationScaffold currentIndex assert', () {
    test('throws an AssertionError when currentIndex equals items.length', () {
      expect(() => _build(_items.length), throwsAssertionError);
    });

    test('throws an AssertionError when currentIndex is negative', () {
      expect(() => _build(-1), throwsAssertionError);
    });

    testWidgets('does not throw when currentIndex is the last valid index', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(home: _build(_items.length - 1)),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('settings screen'), findsOneWidget);
    });
  });
}
