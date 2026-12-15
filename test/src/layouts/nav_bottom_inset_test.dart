/// File: test/src/layouts/nav_bottom_inset_test.dart
/// Module: pillar_ui layouts
/// Description: regression for the lost bottom system inset. A Scaffold with
///   a bottom bar slot drops the inset from the body's padding; when the slot
///   was empty (bar hidden, or rail showing) the body got 0 and its content
///   sat under the gesture area. The empty slot now keeps the inset and the
///   body runs behind it, so the body gets the inset back.
/// Dependencies: flutter_test, pillar_ui.
/// Assumptions: device pixel ratio 1; 400 dp wide shows the bar, 1200 dp the
///   rail; no app bar.
/// Edge Cases: no inset (unchanged), every style, both scaffolds, the
///   two-phase hide of the floating bar easing down to the inset.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';
import 'package:pillar_ui/src/layouts/navigation_chrome.dart'
    show BottomBarSlot;

const _height = 800.0;
const _bodyKey = Key('body');

void _window(WidgetTester tester, {required double width, double inset = 0}) {
  tester.view.physicalSize = Size(width, _height);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = FakeViewPadding(bottom: inset);
  tester.view.viewPadding = FakeViewPadding(bottom: inset);
  addTearDown(tester.view.reset);
}

/// The bottom padding the body received on its last build.
class _Probe {
  var padding = -1.0;
}

enum _Kind { adaptive, shell }

Widget _app({
  required _Kind kind,
  required _Probe probe,
  required NavigationStyle style,
  bool visible = true,
}) {
  final body = Builder(
    key: _bodyKey,
    builder: (context) {
      probe.padding = MediaQuery.paddingOf(context).bottom;
      return const SizedBox.expand();
    },
  );
  const other = AdaptiveNavigationItem(
    label: 'Buscar',
    icon: Icons.search,
    screen: SizedBox.shrink(),
  );
  return MaterialApp(
    home: switch (kind) {
      _Kind.adaptive => AdaptiveNavigationScaffold(
        navStyle: style,
        bottomBarVisible: visible,
        currentIndex: 0,
        onIndexChanged: (_) {},
        items: [
          AdaptiveNavigationItem(label: 'Ler', icon: Icons.book, screen: body),
          other,
        ],
      ),
      _Kind.shell => ShellNavigationScaffold(
        navStyle: style,
        bottomBarVisible: visible,
        navigationShell: body,
        currentIndex: 0,
        onIndexChanged: (_) {},
        items: const [
          AdaptiveNavigationItem(
            label: 'Ler',
            icon: Icons.book,
            screen: SizedBox.shrink(),
          ),
          other,
        ],
      ),
    },
  );
}

void main() {
  for (final kind in _Kind.values) {
    for (final inset in [0.0, 34.0]) {
      group('${kind.name}, inset $inset', () {
        for (final style in NavigationStyle.values) {
          testWidgets('${style.name} bar hidden: the body keeps the inset and '
              'reaches the window bottom', (tester) async {
            _window(tester, width: 400, inset: inset);
            final probe = _Probe();
            await tester.pumpWidget(
              _app(kind: kind, probe: probe, style: style, visible: false),
            );
            await tester.pumpAndSettle();
            expect(find.byType(ScrollableBottomNavBar), findsNothing);
            expect(probe.padding, inset);
            expect(tester.getRect(find.byKey(_bodyKey)).bottom, _height);
          });

          testWidgets('${style.name} rail: the body keeps the inset', (
            tester,
          ) async {
            _window(tester, width: 1200, inset: inset);
            final probe = _Probe();
            await tester.pumpWidget(
              _app(kind: kind, probe: probe, style: style),
            );
            await tester.pumpAndSettle();
            expect(find.byType(NavigationRail), findsOneWidget);
            expect(probe.padding, inset);
            expect(tester.getRect(find.byKey(_bodyKey)).bottom, _height);
          });
        }

        testWidgets('docked bar shown: the body stops above the bar and gets '
            'no padding, as before', (tester) async {
          _window(tester, width: 400, inset: inset);
          final probe = _Probe();
          await tester.pumpWidget(
            _app(kind: kind, probe: probe, style: NavigationStyle.docked),
          );
          await tester.pumpAndSettle();
          final bar = tester.getRect(find.byType(ScrollableBottomNavBar));
          expect(bar.bottom, _height);
          expect(probe.padding, 0);
          expect(tester.getRect(find.byKey(_bodyKey)).bottom, bar.top);
        });

        for (final hide in [true, false]) {
          testWidgets('docked ${hide ? 'hide' : 'show'} moves the body and its '
              'padded bottom a little each frame, never in one jump', (
            tester,
          ) async {
            _window(tester, width: 400, inset: inset);
            final probe = _Probe();
            Widget build(bool visible) => _app(
              kind: kind,
              probe: probe,
              style: NavigationStyle.docked,
              visible: visible,
            );
            await tester.pumpWidget(build(true));
            await tester.pumpAndSettle();
            final shownBottom = tester.getRect(find.byKey(_bodyKey)).bottom;
            if (!hide) {
              await tester.pumpWidget(build(false));
              await tester.pumpAndSettle();
            }
            double bodyBottom() => tester.getRect(find.byKey(_bodyKey)).bottom;
            double paddedBottom() => bodyBottom() - probe.padding;
            final bodyRange = _height - shownBottom;
            final paddedRange = _height - inset - shownBottom;
            expect(paddedRange, greaterThan(0));

            // Read before the flip: the frame pumpWidget draws counts too.
            var lastBody = bodyBottom();
            var lastPadded = paddedBottom();
            await tester.pumpWidget(build(!hide));
            expect((bodyBottom() - lastBody).abs(), lessThan(bodyRange / 4));
            expect(
              (hide ? 1 : -1) * (paddedBottom() - lastPadded),
              greaterThanOrEqualTo(-0.01),
            );
            var bodyStep = 0.0;
            var paddedStep = 0.0;
            for (var frame = 0; frame < 30; frame++) {
              await tester.pump(const Duration(milliseconds: 16));
              final body = bodyBottom();
              final padded = paddedBottom();
              // Hiding moves both down, showing moves both up.
              final sign = hide ? 1 : -1;
              expect(sign * (body - lastBody), greaterThanOrEqualTo(-0.01));
              expect(sign * (padded - lastPadded), greaterThanOrEqualTo(-0.01));
              if ((body - lastBody).abs() > bodyStep) {
                bodyStep = (body - lastBody).abs();
              }
              if ((padded - lastPadded).abs() > paddedStep) {
                paddedStep = (padded - lastPadded).abs();
              }
              lastBody = body;
              lastPadded = padded;
            }
            await tester.pumpAndSettle();
            expect(bodyStep, lessThan(bodyRange / 4));
            expect(paddedStep, lessThan(paddedRange / 4));
            expect(bodyBottom(), hide ? _height : shownBottom);
            expect(probe.padding, hide ? inset : 0);
          });
        }

        testWidgets('floating hide: the pill slides down by the bar height '
            'without the inset (margin plus pill) before it unmounts', (
          tester,
        ) async {
          _window(tester, width: 400, inset: inset);
          final probe = _Probe();
          final pill = find.descendant(
            of: find.byType(ScrollableBottomNavBar),
            matching: find.byType(FloatingNavSurface),
          );
          Widget build(bool visible) => _app(
            kind: kind,
            probe: probe,
            style: NavigationStyle.floating,
            visible: visible,
          );
          await tester.pumpWidget(build(true));
          await tester.pumpAndSettle();
          // Measured against the slot, which itself moves down in phase two.
          double offset() =>
              tester.getRect(pill).top -
              tester.getRect(find.byType(BottomBarSlot)).top;
          final shown = tester.getRect(pill);
          final shownOffset = offset();

          await tester.pumpWidget(build(false));
          var slide = 0.0;
          for (var frame = 0; frame < 30; frame++) {
            await tester.pump(const Duration(milliseconds: 16));
            if (pill.evaluate().isEmpty) break;
            final rect = tester.getRect(pill);
            expect(rect.left, shown.left);
            expect(rect.width, shown.width);
            if (offset() - shownOffset > slide) slide = offset() - shownOffset;
          }
          await tester.pumpAndSettle();
          expect(pill, findsNothing);
          // The pill ends one bar height lower in its slot; the bar no longer
          // includes the inset, which stays below as part of the slot.
          expect(
            slide,
            closeTo(kPillNavBarHeight + kPillNavBarBottomMargin, 0.01),
          );
        });

        testWidgets('floating hide eases from the bar down to the inset, '
            'never below it, and shows back', (tester) async {
          _window(tester, width: 400, inset: inset);
          final probe = _Probe();
          Widget build({bool visible = true}) => _app(
            kind: kind,
            probe: probe,
            style: NavigationStyle.floating,
            visible: visible,
          );
          await tester.pumpWidget(build());
          await tester.pumpAndSettle();
          final shown = tester.getRect(
            find.descendant(
              of: find.byType(ScrollableBottomNavBar),
              matching: find.byType(FloatingNavSurface),
            ),
          );
          final reserved = probe.padding;
          expect(reserved, inset + kPillNavBarHeight + kPillNavBarBottomMargin);
          expect(shown.bottom, _height - inset - kPillNavBarBottomMargin);

          await tester.pumpWidget(build(visible: false));
          var last = probe.padding;
          var largest = 0.0;
          for (var frame = 0; frame < 30; frame++) {
            await tester.pump(const Duration(milliseconds: 16));
            expect(probe.padding, greaterThanOrEqualTo(inset));
            expect(probe.padding, lessThanOrEqualTo(last));
            final step = last - probe.padding;
            if (step > largest) largest = step;
            last = probe.padding;
          }
          await tester.pumpAndSettle();
          expect(probe.padding, inset);
          expect(largest, lessThan((reserved - inset) / 4));

          await tester.pumpWidget(build());
          await tester.pumpAndSettle();
          expect(probe.padding, reserved);
          expect(
            tester.getRect(
              find.descendant(
                of: find.byType(ScrollableBottomNavBar),
                matching: find.byType(FloatingNavSurface),
              ),
            ),
            shown,
          );
        });
      });
    }
  }
}
