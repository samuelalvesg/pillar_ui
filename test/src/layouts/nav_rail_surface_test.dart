import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

void main() {
  const items = [
    AdaptiveNavigationItem(
      label: 'Home',
      icon: Icons.home,
      screen: Text('home screen'),
    ),
    AdaptiveNavigationItem(
      label: 'Agenda',
      icon: Icons.event,
      screen: Text('agenda screen'),
    ),
  ];

  for (final brightness in Brightness.values) {
    testWidgets(
      'the docked rail uses the bar surface in ${brightness.name}, with no '
      'dividing line',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final theme = ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.indigo,
            brightness: brightness,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: AdaptiveNavigationScaffold(
              items: items,
              currentIndex: 0,
              onIndexChanged: (_) {},
              navStyle: NavigationStyle.docked,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
        expect(rail.backgroundColor, theme.colorScheme.surfaceContainer);
        expect(find.byType(VerticalDivider), findsNothing);
      },
    );
  }
}
