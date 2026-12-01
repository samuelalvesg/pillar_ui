/// File: nav_many_destinations_test.dart
/// Module: pillar_ui / layouts
/// Description: With more than `kMaxBottomBarItems` destinations both
///   scaffolds use the rail on a compact width, never the scrolling bar.
/// Dependencies: pillar_ui, flutter_test
/// Assumptions: a 400 dp wide window is below the default rail breakpoint.
/// Edge Cases: exactly 5 destinations still use the bottom bar.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';
import 'package:pillar_ui/src/layouts/scrollable_bottom_nav_bar.dart';

List<AdaptiveNavigationItem> _items(int n) => [
  for (var i = 0; i < n; i++)
    AdaptiveNavigationItem(
      icon: Icons.circle,
      label: 'Item $i',
      screen: const SizedBox.shrink(),
    ),
];

void _compactWindow(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('AdaptiveNavigationScaffold destination count on a compact width', () {
    testWidgets('6 destinations render the rail, not the scrolling bar', (
      tester,
    ) async {
      _compactWindow(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: AdaptiveNavigationScaffold(
            items: _items(6),
            currentIndex: 0,
            onIndexChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(ScrollableBottomNavBar), findsNothing);
    });

    testWidgets('5 destinations keep the bottom bar', (tester) async {
      _compactWindow(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: AdaptiveNavigationScaffold(
            items: _items(5),
            currentIndex: 0,
            onIndexChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ScrollableBottomNavBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });
  });

  group('ShellNavigationScaffold destination count on a compact width', () {
    testWidgets('7 destinations render the rail, not the scrolling bar', (
      tester,
    ) async {
      _compactWindow(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: ShellNavigationScaffold(
            navigationShell: const SizedBox.shrink(),
            items: _items(7),
            currentIndex: 0,
            onIndexChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(ScrollableBottomNavBar), findsNothing);
    });
  });
}
