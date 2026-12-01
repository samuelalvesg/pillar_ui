/// File: nav_badge_semantics_test.dart
/// Module: pillar_ui / layouts
/// Description: The badge count is part of the destination's screen-reader
///   label, in the bottom bar and in the rail.
/// Dependencies: pillar_ui, flutter_test
/// Assumptions: default pattern is "<label>, N unread".
/// Edge Cases: no badge (count 0) keeps the plain label.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

AdaptiveNavigationScaffold _scaffold({
  String Function(int)? badgeSemanticsLabel,
  int badgeCount = 3,
}) => AdaptiveNavigationScaffold(
  currentIndex: 0,
  onIndexChanged: (_) {},
  items: [
    const AdaptiveNavigationItem(
      icon: Icons.home,
      label: 'Home',
      screen: SizedBox.shrink(),
    ),
    AdaptiveNavigationItem(
      icon: Icons.notifications,
      label: 'Notifications',
      badgeCount: badgeCount,
      badgeSemanticsLabel: badgeSemanticsLabel,
      screen: const SizedBox.shrink(),
    ),
  ],
);

void _window(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  for (final entry in {
    'bottom bar': const Size(400, 800),
    'rail': const Size(900, 600),
  }.entries) {
    group('badge semantics in the ${entry.key}', () {
      testWidgets('default pattern is "<label>, N unread"', (tester) async {
        final handle = tester.ensureSemantics();
        _window(tester, entry.value);
        await tester.pumpWidget(MaterialApp(home: _scaffold()));
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel(RegExp('Notifications, 3 unread')),
          findsOneWidget,
        );
        handle.dispose();
      });

      testWidgets('badgeSemanticsLabel overrides the pattern', (tester) async {
        final handle = tester.ensureSemantics();
        _window(tester, entry.value);
        await tester.pumpWidget(
          MaterialApp(
            home: _scaffold(badgeSemanticsLabel: (n) => '$n não lidas'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel(RegExp('Notifications, 3 não lidas')),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel(RegExp('unread')), findsNothing);
        handle.dispose();
      });

      testWidgets('a zero count leaves the plain label', (tester) async {
        final handle = tester.ensureSemantics();
        _window(tester, entry.value);
        await tester.pumpWidget(MaterialApp(home: _scaffold(badgeCount: 0)));
        await tester.pumpAndSettle();

        expect(find.bySemanticsLabel(RegExp('unread')), findsNothing);
        handle.dispose();
      });
    });
  }
}
