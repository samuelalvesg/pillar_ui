import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

void main() {
  const items = [
    AdaptiveNavigationItem(label: 'Home', icon: Icons.home, screen: Text('h')),
    AdaptiveNavigationItem(
      label: 'Agenda',
      icon: Icons.event,
      screen: Text('a'),
    ),
  ];

  Future<void> pump(
    WidgetTester tester,
    NavigationTheme? navTheme, {
    NavigationStyle? navStyle,
  }) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(extensions: [?navTheme]),
        home: AdaptiveNavigationScaffold(
          items: items,
          currentIndex: 0,
          onIndexChanged: (_) {},
          navStyle: navStyle,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  ScrollableBottomNavBar bar(WidgetTester tester) =>
      tester.widget(find.byType(ScrollableBottomNavBar));

  testWidgets('without a theme the navigation floats', (tester) async {
    await pump(tester, null);
    expect(bar(tester).style, NavigationStyle.floating);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('the theme switches the style, the scaffold overrides it', (
    tester,
  ) async {
    const floating = NavigationTheme(style: NavigationStyle.floating);
    await pump(tester, floating);
    expect(bar(tester).style, NavigationStyle.floating);
    expect(find.byType(BackdropFilter), findsNothing);

    await pump(tester, floating, navStyle: NavigationStyle.docked);
    expect(bar(tester).style, NavigationStyle.docked);

    await pump(tester, const NavigationTheme(style: NavigationStyle.docked));
    expect(bar(tester).style, NavigationStyle.docked);
  });

  testWidgets('blur is opt-in and lets the content pass behind', (
    tester,
  ) async {
    await pump(
      tester,
      const NavigationTheme(style: NavigationStyle.floating, blur: true),
    );
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold).first).extendBody,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  for (final (name, theme) in [
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    test('blurred labels keep 4.5:1 over black or white content ($name)', () {
      final scheme = theme.colorScheme;
      final inactive = Color.alphaBlend(
        scheme.onSurface.withValues(alpha: 0.68),
        scheme.surfaceContainer,
      );
      for (final content in [Colors.black, Colors.white]) {
        final surface = Color.alphaBlend(
          scheme.surfaceContainer.withValues(alpha: kBlurredNavOpacity),
          content,
        );
        expect(_contrast(inactive, surface), greaterThanOrEqualTo(4.5));
      }
    });
  }
}
