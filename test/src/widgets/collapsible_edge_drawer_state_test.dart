/// File: collapsible_edge_drawer_state_test.dart
/// Module: pillar_ui / widgets
/// Description: The child of `CollapsibleEdgeDrawer` stays mounted while the
///   drawer is closed, so typed text and scroll position survive a close and
///   reopen.
/// Dependencies: pillar_ui, flutter_test
/// Assumptions: a 48 dp edge tab and a 200 dp panel.
/// Edge Cases: text and scroll are checked through their controllers.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

class _Host extends StatefulWidget {
  const _Host({required this.controller, required this.scroll});

  final TextEditingController controller;
  final ScrollController scroll;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  bool open = true;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: CollapsibleEdgeDrawer(
          isOpen: open,
          onToggleOpen: () => setState(() => open = !open),
          toggleTooltip: 'Toggle panel',
          child: Column(
            children: [
              TextField(controller: widget.controller),
              Expanded(
                child: ListView(
                  controller: widget.scroll,
                  children: [
                    for (var i = 0; i < 60; i++)
                      SizedBox(height: 48, child: Text('row $i')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// `find.byTooltip` only knows the framework `Tooltip`; material_ui ships its
// own class, and with `excludeFromSemantics` set it matches nothing.
final _toggle = find.byWidgetPredicate(
  (w) => w is Tooltip && w.message == 'Toggle panel',
);

void main() {
  group('CollapsibleEdgeDrawer keeps the child state', () {
    testWidgets('typed text survives a close and reopen', (tester) async {
      final controller = TextEditingController();
      final scroll = ScrollController();
      addTearDown(controller.dispose);
      addTearDown(scroll.dispose);
      await tester.pumpWidget(_Host(controller: controller, scroll: scroll));

      await tester.enterText(find.byType(TextField), 'draft note');
      await tester.tap(_toggle);
      await tester.pumpAndSettle();
      await tester.tap(_toggle);
      await tester.pumpAndSettle();

      expect(controller.text, 'draft note');
      expect(find.text('draft note'), findsOneWidget);
    });

    testWidgets('scroll position survives a close and reopen', (tester) async {
      final controller = TextEditingController();
      final scroll = ScrollController();
      addTearDown(controller.dispose);
      addTearDown(scroll.dispose);
      await tester.pumpWidget(_Host(controller: controller, scroll: scroll));

      scroll.jumpTo(400);
      await tester.pump();
      await tester.tap(_toggle);
      await tester.pumpAndSettle();
      await tester.tap(_toggle);
      await tester.pumpAndSettle();

      expect(scroll.offset, 400);
    });
  });
}
