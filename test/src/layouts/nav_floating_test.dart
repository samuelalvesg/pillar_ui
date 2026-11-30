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

  testWidgets('floating bar keeps a margin, labels and tap targets', (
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
        (w) => w is Material && w.borderRadius != null && w.elevation == 3,
      ),
    );
    final rect = tester.getRect(surface);
    expect(rect.left, 12);
    expect(rect.right, 388);
    expect(rect.bottom, 788);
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
    expect(rect.left, 12);
    expect(rect.top, 12);
    expect(rect.bottom, 788);
    expect(
      tester
          .widget<NavigationRail>(find.byType(NavigationRail))
          .backgroundColor,
      Colors.transparent,
    );
    expect(tester.takeException(), isNull);
  });
}
