import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

const _builders = {'light': AppTheme.light, 'dark': AppTheme.dark};

const _windows = <Size>[
  Size(320, 568),
  Size(360, 640),
  Size(360, 800),
  Size(800, 360),
  Size(1280, 800),
  Size(1700, 900),
];

Future<void> _pump(
  WidgetTester tester,
  ThemeData theme,
  Size window,
  Widget body,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = window;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(body: body),
    ),
  );
  await tester.pumpAndSettle();
}

Widget _anchor({required bool fullScreen}) => SearchAnchor.bar(
  isFullScreen: fullScreen,
  suggestionsBuilder: (context, controller) => [
    const ListTile(title: Text('suggestion')),
  ],
);

/// The surface of the open search view.
Rect _viewRect(WidgetTester tester) => tester.getRect(
  find
      .ancestor(of: find.text('suggestion'), matching: find.byType(Material))
      .first,
);

Future<void> _openView(WidgetTester tester) async {
  await tester.tap(find.byType(SearchBar));
  await tester.pumpAndSettle();
}

void main() {
  for (final MapEntry(key: name, value: build) in _builders.entries) {
    group(name, () {
      for (final window in _windows) {
        final label = '${window.width.toInt()}x${window.height.toInt()}';
        final capped = math.min(window.width, 720.0);

        testWidgets('search bar is at most 720 wide at $label', (tester) async {
          await _pump(
            tester,
            build(),
            window,
            const Center(child: SearchBar()),
          );

          expect(tester.takeException(), isNull);
          expect(tester.getSize(find.byType(SearchBar)).width, capped);
        });

        testWidgets('docked search view stays on screen at $label', (
          tester,
        ) async {
          await _pump(
            tester,
            build(),
            window,
            Center(child: _anchor(fullScreen: false)),
          );
          await _openView(tester);

          expect(tester.takeException(), isNull);
          final view = _viewRect(tester);
          expect(view.width, capped);
          expect(view.left, greaterThanOrEqualTo(0));
          expect(view.right, lessThanOrEqualTo(window.width));
          expect(view.bottom, lessThanOrEqualTo(window.height));
        });

        testWidgets('full-screen search view fills $label', (tester) async {
          await _pump(
            tester,
            build(),
            window,
            Center(child: _anchor(fullScreen: true)),
          );
          await _openView(tester);

          expect(tester.takeException(), isNull);
          expect(_viewRect(tester), Offset.zero & window);
        });

        testWidgets('bottom sheet keeps the 640 default at $label', (
          tester,
        ) async {
          final theme = build();
          await _pump(
            tester,
            theme,
            window,
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (_) =>
                      const SizedBox(width: double.infinity, height: 120),
                ),
                child: const Text('open'),
              ),
            ),
          );
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();

          expect(theme.bottomSheetTheme.constraints, isNull);
          expect(
            tester
                .getSize(
                  find.descendant(
                    of: find.byType(BottomSheet),
                    matching: find.byType(Material),
                  ),
                )
                .width,
            math.min(window.width, 640),
          );
        });
      }

      testWidgets('a parent that forces the width still wins', (tester) async {
        await _pump(
          tester,
          build(),
          const Size(1280, 800),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [_anchor(fullScreen: false)],
          ),
        );

        expect(tester.getSize(find.byType(SearchBar)).width, 1280);

        await _openView(tester);

        expect(_viewRect(tester).left, 0);
        expect(_viewRect(tester).width, 720);
      });

      for (final (text, width) in [('a', 112.0), ('long item ' * 20, 280.0)]) {
        testWidgets('popup menu keeps the default width $width', (
          tester,
        ) async {
          await _pump(
            tester,
            build(),
            const Size(1280, 800),
            PopupMenuButton<int>(
              itemBuilder: (_) => [PopupMenuItem(value: 1, child: Text(text))],
            ),
          );
          await tester.tap(find.byType(PopupMenuButton<int>));
          await tester.pumpAndSettle();

          final surface = find
              .ancestor(of: find.text(text), matching: find.byType(Material))
              .first;
          expect(tester.getSize(surface).width, width);
        });
      }
    });
  }
}
