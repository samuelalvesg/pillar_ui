import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance() + 0.05, lb = b.computeLuminance() + 0.05;
  return la > lb ? la / lb : lb / la;
}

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
  ];

  for (final (name, width) in [('bar', 400.0), ('rail', 1200.0)]) {
    testWidgets('glass $name keeps names, taps and the accent colour', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var selected = -1;
      final theme = AppTheme.light(seedColor: Colors.teal);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: AdaptiveNavigationScaffold(
            items: items,
            currentIndex: 0,
            onIndexChanged: (i) => selected = i,
            navStyle: NavigationStyle.glass,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.text('Agenda'), findsOneWidget);
      final home = find.byIcon(Icons.home);
      expect(
        tester.widget<Icon>(home).color ??
            IconTheme.of(tester.element(home)).color,
        glassNavAccent(theme.colorScheme),
      );
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.tap(find.byIcon(Icons.event_outlined));
      expect(selected, 1);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }

  testWidgets('the glass bar is a low pill with the label under the icon', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: AdaptiveNavigationScaffold(
          items: items,
          currentIndex: 0,
          onIndexChanged: (_) {},
          navStyle: NavigationStyle.glass,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final surface = tester.getRect(find.byType(BackdropFilter));
    expect(surface.height, kGlassNavBarHeight);
    expect(surface.left, 20);
    expect(800 - surface.bottom, 16);
    final icon = tester.getRect(find.byIcon(Icons.home));
    final label = tester.getRect(find.text('Home'));
    expect(label.top - icon.bottom, lessThanOrEqualTo(1));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('the floating bar keeps its height', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ScrollableBottomNavBar(
            items: items,
            currentIndex: 0,
            onIndexChanged: (_) {},
            style: NavigationStyle.floating,
          ),
        ),
      ),
    );
    expect(
      tester
          .widget<ScrollableBottomNavBar>(find.byType(ScrollableBottomNavBar))
          .barHeight,
      64,
    );
  });

  for (final seed in [
    AppColors.primary,
    Colors.teal,
    Colors.red,
    Colors.amber,
    Colors.indigo,
  ]) {
    test('glass labels keep 4.5:1 over any content (seed $seed)', () {
      for (final theme in [
        AppTheme.light(seedColor: seed),
        AppTheme.dark(seedColor: seed),
      ]) {
        for (final content in [Colors.black, Colors.white]) {
          final surface = Color.alphaBlend(
            Colors.black.withValues(alpha: kGlassNavOpacity),
            content,
          );
          for (final colour in [
            glassNavAccent(theme.colorScheme),
            Color.alphaBlend(kGlassNavInactive, surface),
          ]) {
            expect(_contrast(colour, surface), greaterThanOrEqualTo(4.5));
          }
        }
      }
    });
  }
}
