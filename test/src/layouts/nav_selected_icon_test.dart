import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

void main() {
  const items = [
    AdaptiveNavigationItem(
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      screen: Text('h'),
    ),
    AdaptiveNavigationItem(
      label: 'Agenda',
      icon: Icons.event_outlined,
      selectedIcon: Icons.event,
      screen: Text('a'),
    ),
    AdaptiveNavigationItem(
      label: 'Plain',
      icon: Icons.star_outline,
      screen: Text('p'),
    ),
  ];

  for (final (name, width) in [('bar', 400.0), ('rail', 1200.0)]) {
    testWidgets('$name fills only the selected icon and swaps on tap', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var current = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => AdaptiveNavigationScaffold(
              items: items,
              currentIndex: current,
              onIndexChanged: (i) => setState(() => current = i),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.home), findsOneWidget);
      expect(find.byIcon(Icons.event_outlined), findsOneWidget);
      expect(find.byIcon(Icons.event), findsNothing);

      await tester.tap(find.byIcon(Icons.event_outlined));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.event), findsOneWidget);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);

      // Without a selected icon the same one is kept.
      await tester.tap(find.byIcon(Icons.star_outline));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.star_outline), findsOneWidget);
    });
  }
}
