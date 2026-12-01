import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pillar_ui/pillar_ui.dart';

const _list = Key('list');
const _detail = Key('detail');
const _empty = Key('empty');
const _support = Key('support');
const _field = Key('field');

Future<void> _pump(
  WidgetTester tester,
  double width, {
  bool hasDetail = true,
  bool supporting = false,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ListDetailLayout(
          list: const Column(
            children: [
              TextField(key: _field),
              Text('L', key: _list),
            ],
          ),
          detail: hasDetail ? const Text('D', key: _detail) : null,
          emptyDetail: const Text('E', key: _empty),
          supporting: supporting ? const Text('S', key: _support) : null,
        ),
      ),
    ),
  );
}

void main() {
  group('decidePanes', () {
    PaneLayout p(
      WindowClass c, {
      bool d = true,
      bool s = true,
      bool o = true,
    }) => decidePanes(
      windowClass: c,
      hasDetail: d,
      hasSupporting: s,
      supportingOpen: o,
    );

    test('compact and medium show one pane', () {
      for (final c in [WindowClass.compact, WindowClass.medium]) {
        expect(p(c).showList, isFalse);
        expect(p(c).showDetail, isTrue);
        expect(p(c, d: false).showList, isTrue);
        expect(p(c, d: false).showDetail, isFalse);
        expect(p(c).showSupportingToggle, isFalse);
      }
    });

    test('expanded and large show list and detail without supporting', () {
      for (final c in [WindowClass.expanded, WindowClass.large]) {
        for (final d in [true, false]) {
          expect(p(c, d: d).showList, isTrue);
          expect(p(c, d: d).showDetail, isTrue);
        }
        expect(p(c).showSupporting, isFalse);
        expect(p(c).showSupportingToggle, isFalse);
      }
    });

    test('supporting only at extraLarge, when given and open', () {
      expect(p(WindowClass.extraLarge).showSupporting, isTrue);
      expect(p(WindowClass.extraLarge, o: false).showSupporting, isFalse);
      expect(p(WindowClass.extraLarge, o: false).showSupportingToggle, isTrue);
      expect(p(WindowClass.extraLarge, s: false).showSupportingToggle, isFalse);
    });
  });

  group('ListDetailLayout widths', () {
    testWidgets('compact with detail shows the detail only', (t) async {
      await _pump(t, 599);
      expect(t.takeException(), isNull);
      expect(find.byKey(_detail).hitTestable(), findsOneWidget);
      expect(find.byKey(_list).hitTestable(), findsNothing);
      expect(find.byKey(_empty).hitTestable(), findsNothing);
    });

    testWidgets('compact without detail shows the list, not emptyDetail', (
      t,
    ) async {
      await _pump(t, 599, hasDetail: false);
      expect(find.byKey(_list), findsOneWidget);
      expect(find.byKey(_empty), findsNothing);
      expect(t.getSize(find.byKey(_list)).width, greaterThan(0));
    });

    testWidgets('medium (600) still one pane', (t) async {
      await _pump(t, 600, hasDetail: false);
      expect(find.byKey(_list), findsOneWidget);
      expect(find.byKey(_empty), findsNothing);
    });

    for (final w in [1199.0, 1200.0, 1599.0]) {
      testWidgets('$w dp: list and detail visible', (t) async {
        await _pump(t, w);
        expect(t.takeException(), isNull);
        expect(find.byKey(_list), findsOneWidget);
        expect(find.byKey(_detail), findsOneWidget);
        expect(find.byKey(_support), findsNothing);
      });
    }

    testWidgets('wide without detail shows emptyDetail', (t) async {
      await _pump(t, 1200, hasDetail: false);
      expect(find.byKey(_empty), findsOneWidget);
    });

    testWidgets('1600 dp shows the supporting pane', (t) async {
      await _pump(t, 1600, supporting: true);
      expect(find.byKey(_support), findsOneWidget);
      expect(find.byKey(_list), findsOneWidget);
      expect(find.byKey(_detail), findsOneWidget);
    });

    testWidgets('list keeps 360 dp at 1200', (t) async {
      await _pump(t, 1200);
      final listBox = t.getRect(
        find
            .ancestor(of: find.byKey(_list), matching: find.byType(SizedBox))
            .first,
      );
      expect(listBox.width, 360);
    });
  });

  group('resize', () {
    testWidgets('keeps the selected detail and typed text', (t) async {
      await _pump(t, 1200);
      await t.enterText(find.byKey(_field), 'hello');
      await _pump(t, 599);
      expect(t.takeException(), isNull);
      expect(find.byKey(_detail), findsOneWidget);
      await _pump(t, 1200);
      expect(find.byKey(_detail), findsOneWidget);
      final field = t.widget<TextField>(
        find.byKey(_field, skipOffstage: false),
      );
      expect(field.key, _field);
      expect(
        find.descendant(
          of: find.byKey(_field, skipOffstage: false),
          matching: find.text('hello', skipOffstage: false),
        ),
        findsOneWidget,
      );
    });
  });

  group('supporting pane', () {
    testWidgets('collapses and expands with 48 dp targets', (t) async {
      await _pump(t, 1600, supporting: true);
      final collapse = find.byTooltip('Recolher painel');
      expect(collapse, findsOneWidget);
      var size = t.getSize(collapse);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));

      await t.tap(collapse);
      await t.pump();
      expect(find.byKey(_support), findsNothing);
      final expand = find.byTooltip('Expandir painel');
      expect(expand, findsOneWidget);
      size = t.getSize(expand);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));

      await t.tap(expand);
      await t.pump();
      expect(find.byKey(_support), findsOneWidget);
    });

    testWidgets('no toggle below 1600', (t) async {
      await _pump(t, 1599, supporting: true);
      expect(find.byTooltip('Recolher painel'), findsNothing);
    });
  });
}
