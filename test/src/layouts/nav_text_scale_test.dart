/// File: test/src/layouts/nav_text_scale_test.dart
/// Module: pillar_ui layouts
/// Description: the bottom bar grows with large text, so the label is never
///   clipped and the destinations keep their touch targets.
/// Dependencies: flutter_test, pillar_ui.
/// Assumptions: device pixel ratio 1; the label line is taller than its font
///   size, so the bar must grow by the line, not the font size.
/// Edge Cases: every style, text scale 2.0 and 3.0.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

void main() {
  const items = [
    AdaptiveNavigationItem(label: 'Home', icon: Icons.home, screen: Text('h')),
    AdaptiveNavigationItem(
      label: 'Agenda',
      icon: Icons.event,
      screen: Text('a'),
    ),
  ];

  for (final style in NavigationStyle.values) {
    for (final scale in [2.0, 3.0]) {
      testWidgets('${style.name} bar at text scale $scale: label fits, '
          'targets hold', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: AdaptiveNavigationScaffold(
              items: items,
              currentIndex: 0,
              onIndexChanged: (_) {},
              navStyle: style,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final bar = find.byType(ScrollableBottomNavBar);
        final label = tester.getRect(
          find.descendant(of: bar, matching: find.text('Agenda')),
        );
        final item = tester.getRect(
          find.ancestor(
            of: find.descendant(of: bar, matching: find.text('Agenda')),
            matching: find.byType(InkWell),
          ),
        );
        expect(label.top, greaterThanOrEqualTo(item.top));
        expect(label.bottom, lessThanOrEqualTo(item.bottom));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
      });
    }
  }
}
