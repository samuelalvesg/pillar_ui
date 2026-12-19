/// File: collapsible_edge_drawer_closed_test.dart
/// Module: pillar_ui / widgets
/// Description: While closed, the child of `CollapsibleEdgeDrawer` stays
///   mounted but leaves semantics, focus and hit testing; while open it is
///   reachable.
/// Dependencies: pillar_ui, flutter_test
/// Assumptions: the child is a `TextButton` labelled 'Panel action'.
/// Edge Cases: the closed child is clipped to zero width, so the tap test
///   uses `warnIfMissed: false`; the IgnorePointer ancestor check proves the
///   cause. Focus traversal itself is only checked through the ExcludeFocus
///   ancestor, not by moving focus.
library;

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

const _label = 'Panel action';

Widget _host({required bool isOpen, required VoidCallback onAction}) {
  return MaterialApp(
    home: Scaffold(
      body: CollapsibleEdgeDrawer(
        isOpen: isOpen,
        onToggleOpen: () {},
        toggleTooltip: 'Toggle panel',
        child: TextButton(onPressed: onAction, child: const Text(_label)),
      ),
    ),
  );
}

Finder _ancestor<T extends Widget>(bool Function(T) excluding) => find.ancestor(
  of: find.text(_label, skipOffstage: false),
  matching: find.byWidgetPredicate((w) => w is T && excluding(w)),
);

void main() {
  group('CollapsibleEdgeDrawer closed', () {
    testWidgets('keeps the child mounted', (tester) async {
      await tester.pumpWidget(_host(isOpen: false, onAction: () {}));
      await tester.pumpAndSettle();

      expect(find.text(_label, skipOffstage: false), findsOneWidget);
    });

    testWidgets('child is not in the semantics tree', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(isOpen: false, onAction: () {}));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel(_label), findsNothing);
      expect(find.bySemanticsLabel('Toggle panel'), findsWidgets);
      handle.dispose();
    });

    testWidgets('child has an excluding ExcludeSemantics ancestor', (
      tester,
    ) async {
      await tester.pumpWidget(_host(isOpen: false, onAction: () {}));

      expect(
        _ancestor<ExcludeSemantics>((w) => w.excluding),
        findsOneWidget,
      );
    });

    testWidgets('child has an excluding ExcludeFocus ancestor', (
      tester,
    ) async {
      await tester.pumpWidget(_host(isOpen: false, onAction: () {}));

      expect(_ancestor<ExcludeFocus>((w) => w.excluding), findsOneWidget);
    });

    testWidgets('child has an ignoring IgnorePointer ancestor', (
      tester,
    ) async {
      await tester.pumpWidget(_host(isOpen: false, onAction: () {}));

      expect(_ancestor<IgnorePointer>((w) => w.ignoring), findsOneWidget);
    });

    testWidgets('a tap on the child does not invoke its onPressed', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_host(isOpen: false, onAction: () => taps++));
      await tester.pumpAndSettle();

      await tester.tap(
        find.text(_label, skipOffstage: false),
        warnIfMissed: false,
      );
      await tester.pump();

      expect(taps, 0);
    });
  });

  group('CollapsibleEdgeDrawer open', () {
    testWidgets('child is in the semantics tree', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(isOpen: true, onAction: () {}));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel(_label), findsOneWidget);
      handle.dispose();
    });

    testWidgets('a tap on the child invokes its onPressed once', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_host(isOpen: true, onAction: () => taps++));
      await tester.pumpAndSettle();

      await tester.tap(find.text(_label));
      await tester.pump();

      expect(taps, 1);
    });

    testWidgets('no ancestor excludes the child', (tester) async {
      await tester.pumpWidget(_host(isOpen: true, onAction: () {}));

      expect(_ancestor<ExcludeSemantics>((w) => w.excluding), findsNothing);
      expect(_ancestor<IgnorePointer>((w) => w.ignoring), findsNothing);
    });
  });
}
