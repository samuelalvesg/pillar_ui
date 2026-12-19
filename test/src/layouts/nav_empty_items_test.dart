/// File: nav_empty_items_test.dart
/// Module: pillar_ui / layouts
/// Description: Empty `items` and an out-of-range `currentIndex` render an
///   empty body instead of throwing.
/// Dependencies: pillar_ui, flutter_test
/// Assumptions: debug builds still assert a valid `currentIndex` on
///   `AdaptiveNavigationScaffold` when `items` is not empty, so only the
///   shell scaffold is tested with a bad index.
/// Edge Cases: the shell keeps its navigation when the index is bad.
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

void main() {
  group('AdaptiveNavigationScaffold with empty items', () {
    testWidgets('renders an empty body without throwing', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AdaptiveNavigationScaffold(
            items: const [],
            currentIndex: 0,
            onIndexChanged: (_) {},
            title: 'Empty',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Empty'), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });
  });

  group('ShellNavigationScaffold guards', () {
    testWidgets('empty items render an empty body without throwing', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ShellNavigationScaffold(
            navigationShell: const Text('router content'),
            items: const [],
            currentIndex: 0,
            onIndexChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(Scaffold), findsOneWidget);
    });

    for (final index in [-1, 2, 99]) {
      testWidgets('currentIndex $index shows an empty body, no throw', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            home: ShellNavigationScaffold(
              navigationShell: const Text('router content'),
              items: _items,
              currentIndex: index,
              onIndexChanged: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('router content'), findsNothing);
        expect(find.text('Home'), findsWidgets);
      });
    }

    testWidgets('a valid currentIndex shows the router content', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ShellNavigationScaffold(
            navigationShell: const Text('router content'),
            items: _items,
            currentIndex: 1,
            onIndexChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('router content'), findsOneWidget);
    });
  });
}
