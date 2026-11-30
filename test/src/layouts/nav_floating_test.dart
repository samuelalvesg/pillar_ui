import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

void main() {
  const items = [
    AdaptiveNavigationItem(label: 'Home', icon: Icons.home, screen: Text('h')),
    AdaptiveNavigationItem(
      label: 'Agenda',
      icon: Icons.event,
      screen: Text('agenda screen'),
    ),
  ];

  Future<void> pump(
    WidgetTester tester,
    NavigationStyle style, {
    double width = 400,
    ValueChanged<int>? onChanged,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: AdaptiveNavigationScaffold(
          items: items,
          currentIndex: 0,
          onIndexChanged: onChanged ?? (_) {},
          navStyle: style,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('docked, the default, spans the window', (tester) async {
    await pump(tester, NavigationStyle.docked);
    expect(tester.getSize(find.byType(ScrollableBottomNavBar)).width, 400);
    expect(find.text('Agenda'), findsOneWidget);
    final bar = tester.getRect(find.byType(ScrollableBottomNavBar));
    expect(bar.bottom, 800);
  });

  testWidgets('floating bar is a low pill with labels and tap targets', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var selected = -1;
    await pump(
      tester,
      NavigationStyle.floating,
      onChanged: (i) => selected = i,
    );

    final surface = find.descendant(
      of: find.byType(ScrollableBottomNavBar),
      matching: find.byWidgetPredicate(
        (w) => w is Material && w.shape != null && w.elevation == 3,
      ),
    );
    final rect = tester.getRect(surface);
    expect(rect.left, kPillNavBarSideMargin);
    expect(rect.right, 400 - kPillNavBarSideMargin);
    expect(rect.bottom, 800 - kPillNavBarBottomMargin);
    expect(rect.height, kPillNavBarHeight);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    await tester.tap(find.text('Agenda'));
    expect(selected, 1);
    semantics.dispose();
  });

  testWidgets('floating rail is inset and transparent over its surface', (
    tester,
  ) async {
    await pump(tester, NavigationStyle.floating, width: 1200);
    final rect = tester.getRect(find.byType(NavigationRail));
    expect(rect.left, kFloatingRailMargin);
    expect(rect.top, kFloatingRailMargin + kFloatingRailInset);
    expect(rect.bottom, 800 - kFloatingRailMargin - kFloatingRailInset);
    expect(
      tester
          .widget<NavigationRail>(find.byType(NavigationRail))
          .backgroundColor,
      Colors.transparent,
    );
    expect(tester.takeException(), isNull);
  });
}
