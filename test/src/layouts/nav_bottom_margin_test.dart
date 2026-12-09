/// File: test/src/layouts/nav_bottom_margin_test.dart
/// Module: pillar_ui layouts
/// Description: the gap under the floating pill is a per-app setting
///   (`floatingBarBottomMargin` on both scaffolds, the bar and
///   `NavigationTheme`). The default keeps the pill where it was; a custom
///   value moves it by exactly that much, above the system inset, and the
///   body's bottom padding follows through the hide/show animation.
/// Dependencies: flutter_test, pillar_ui.
/// Assumptions: device pixel ratio 1, window 400 x 800, so logical and
///   physical sizes match; no app bar.
/// Edge Cases: system gesture inset, right-to-left, large text, docked style
///   (ignores the margin), theme value versus scaffold override.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

const _width = 400.0;
const _height = 800.0;

void _window(WidgetTester tester, {double inset = 0}) {
  tester.view.physicalSize = const Size(_width, _height);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = FakeViewPadding(bottom: inset);
  tester.view.viewPadding = FakeViewPadding(bottom: inset);
  addTearDown(tester.view.reset);
}

Finder _pill() => find.descendant(
  of: find.byType(ScrollableBottomNavBar),
  matching: find.byWidgetPredicate(
    (w) => w is Material && w.shape is RoundedRectangleBorder,
  ),
);

const _items = [
  AdaptiveNavigationItem(
    label: 'Ler',
    icon: Icons.book,
    screen: SizedBox.shrink(),
  ),
  AdaptiveNavigationItem(
    label: 'Buscar',
    icon: Icons.search,
    screen: SizedBox.shrink(),
  ),
];

/// Records the bottom padding the body receives on its last build.
class _Probe {
  var padding = -1.0;
}

enum _Kind { adaptive, shell }

Widget _app({
  required _Kind kind,
  required _Probe probe,
  double? margin,
  NavigationTheme? theme,
  bool visible = true,
  NavigationStyle style = NavigationStyle.floating,
  TextDirection direction = TextDirection.ltr,
  double textScale = 1,
}) {
  final body = Builder(
    builder: (context) {
      probe.padding = MediaQuery.paddingOf(context).bottom;
      return const SizedBox.expand();
    },
  );
  final Widget scaffold = switch (kind) {
    _Kind.adaptive => AdaptiveNavigationScaffold(
      navStyle: theme == null ? style : null,
      floatingBarBottomMargin: margin,
      bottomBarVisible: visible,
      currentIndex: 0,
      onIndexChanged: (_) {},
      items: [
        AdaptiveNavigationItem(label: 'Ler', icon: Icons.book, screen: body),
        _items[1],
      ],
    ),
    _Kind.shell => ShellNavigationScaffold(
      navStyle: theme == null ? style : null,
      floatingBarBottomMargin: margin,
      bottomBarVisible: visible,
      navigationShell: body,
      currentIndex: 0,
      onIndexChanged: (_) {},
      items: _items,
    ),
  };
  return MaterialApp(
    theme: ThemeData(extensions: [?theme]),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: Directionality(textDirection: direction, child: child!),
    ),
    home: scaffold,
  );
}

void main() {
  test('the theme default is the old constant', () {
    expect(const NavigationTheme().floatingBarBottomMargin, 16);
    expect(kPillNavBarBottomMargin, 16);
    expect(
      const NavigationTheme().copyWith(floatingBarBottomMargin: 11),
      isA<NavigationTheme>().having(
        (t) => t.floatingBarBottomMargin,
        'floatingBarBottomMargin',
        11,
      ),
    );
    expect(
      const NavigationTheme(
        floatingBarBottomMargin: 11,
      ).copyWith(style: NavigationStyle.glass).floatingBarBottomMargin,
      11,
    );
  });

  for (final kind in _Kind.values) {
    for (final inset in [0.0, 34.0]) {
      group('${kind.name}, system inset $inset', () {
        testWidgets('default: the pill sits 16 above the safe area, as '
            'before', (tester) async {
          _window(tester, inset: inset);
          final probe = _Probe();
          await tester.pumpWidget(_app(kind: kind, probe: probe));
          await tester.pumpAndSettle();
          final byDefault = tester.getRect(_pill());

          expect(byDefault.bottom, _height - inset - kPillNavBarBottomMargin);
          expect(byDefault.height, kPillNavBarHeight);
          expect(byDefault.center.dx, _width / 2);
          expect(
            probe.padding,
            inset + kPillNavBarHeight + kPillNavBarBottomMargin,
          );

          await tester.pumpWidget(
            _app(kind: kind, probe: probe, margin: kPillNavBarBottomMargin),
          );
          await tester.pumpAndSettle();
          expect(tester.getRect(_pill()), byDefault);
        });

        testWidgets('a custom margin moves the pill by exactly the '
            'difference and the body padding follows', (tester) async {
          _window(tester, inset: inset);
          final probe = _Probe();
          await tester.pumpWidget(_app(kind: kind, probe: probe));
          await tester.pumpAndSettle();
          final before = tester.getRect(_pill());
          final paddingBefore = probe.padding;

          await tester.pumpWidget(_app(kind: kind, probe: probe, margin: 11));
          await tester.pumpAndSettle();
          final lower = tester.getRect(_pill());

          expect(lower, before.translate(0, 5));
          expect(lower.bottom, _height - inset - 11);
          expect(probe.padding, paddingBefore - 5);
          expect(tester.takeException(), isNull);
        });

        testWidgets('hide and show end states keep the custom margin', (
          tester,
        ) async {
          _window(tester, inset: inset);
          final probe = _Probe();
          await tester.pumpWidget(_app(kind: kind, probe: probe, margin: 11));
          await tester.pumpAndSettle();
          final shown = tester.getRect(_pill());
          final reserved = probe.padding;
          expect(reserved, inset + kPillNavBarHeight + 11);

          await tester.pumpWidget(
            _app(kind: kind, probe: probe, margin: 11, visible: false),
          );
          await tester.pumpAndSettle();
          expect(find.byType(ScrollableBottomNavBar), findsNothing);
          // Hidden, the margin leaves nothing behind and the body keeps the
          // system inset.
          expect(probe.padding, inset);

          await tester.pumpWidget(_app(kind: kind, probe: probe, margin: 11));
          await tester.pumpAndSettle();
          expect(tester.getRect(_pill()), shown);
          expect(probe.padding, reserved);
        });
      });
    }
  }

  for (final kind in _Kind.values) {
    testWidgets('${kind.name}: the theme value applies when the scaffold '
        'passes none, and the scaffold value wins over it', (tester) async {
      _window(tester);
      final probe = _Probe();
      await tester.pumpWidget(
        _app(
          kind: kind,
          probe: probe,
          theme: const NavigationTheme(floatingBarBottomMargin: 11),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(_pill()).bottom, _height - 11);

      await tester.pumpWidget(
        _app(
          kind: kind,
          probe: probe,
          margin: 30,
          theme: const NavigationTheme(floatingBarBottomMargin: 11),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(_pill()).bottom, _height - 30);
    });
  }

  test('the margin eases with a theme animation; the style switches at the '
      'midpoint', () {
    const a = NavigationTheme(floatingBarBottomMargin: 16);
    const b = NavigationTheme(
      style: NavigationStyle.glass,
      floatingBarBottomMargin: 8,
    );
    expect(a.lerp(b, 0.25).floatingBarBottomMargin, 14);
    expect(a.lerp(b, 0.25).style, NavigationStyle.floating);
    expect(a.lerp(b, 0.75).floatingBarBottomMargin, 10);
    expect(a.lerp(b, 0.75).style, NavigationStyle.glass);
    expect(a.lerp(null, 0.5), same(a));
  });

  testWidgets('glass follows the margin too', (tester) async {
    _window(tester);
    final probe = _Probe();
    await tester.pumpWidget(
      _app(
        kind: _Kind.adaptive,
        probe: probe,
        margin: 11,
        style: NavigationStyle.glass,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(BackdropFilter)).bottom, _height - 11);
  });

  testWidgets('right-to-left: same vertical gap, still centred', (
    tester,
  ) async {
    _window(tester);
    final probe = _Probe();
    await tester.pumpWidget(
      _app(kind: _Kind.adaptive, probe: probe, margin: 11),
    );
    await tester.pumpAndSettle();
    final ltr = tester.getRect(_pill());

    await tester.pumpWidget(
      _app(
        kind: _Kind.adaptive,
        probe: probe,
        margin: 11,
        direction: TextDirection.rtl,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(_pill()), ltr);
  });

  testWidgets('large text grows the pill upward, the gap stays', (
    tester,
  ) async {
    _window(tester);
    final probe = _Probe();
    await tester.pumpWidget(
      _app(kind: _Kind.shell, probe: probe, margin: 11, textScale: 2),
    );
    await tester.pumpAndSettle();
    final pill = tester.getRect(_pill());
    expect(pill.bottom, _height - 11);
    expect(pill.height, greaterThan(kPillNavBarHeight));
    expect(probe.padding, pill.height + 11);
    expect(tester.takeException(), isNull);
  });

  testWidgets('docked ignores the margin', (tester) async {
    _window(tester);
    final probe = _Probe();
    await tester.pumpWidget(
      _app(kind: _Kind.adaptive, probe: probe, style: NavigationStyle.docked),
    );
    await tester.pumpAndSettle();
    final byDefault = tester.getRect(find.byType(ScrollableBottomNavBar));
    expect(byDefault.bottom, _height);

    await tester.pumpWidget(
      _app(
        kind: _Kind.adaptive,
        probe: probe,
        margin: 40,
        style: NavigationStyle.docked,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(ScrollableBottomNavBar)), byDefault);
  });
}
