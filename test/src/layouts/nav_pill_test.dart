/// File: test/src/layouts/nav_pill_test.dart
/// Module: pillar_ui layouts
/// Description: the floating bottom bar is a pill as wide as its
///   destinations, drawn over the content; hiding it moves the pill, not a
///   full-width strip.
/// Dependencies: flutter_test, pillar_ui.
/// Assumptions: device pixel ratio 1, so logical and physical sizes match.
/// Edge Cases: more destinations than fit (scroll), reduced motion, the shell
///   scaffold.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';
import 'package:pillar_ui/src/layouts/navigation_chrome.dart';
import 'package:pillar_ui/src/layouts/navigation_style.dart'
    show kPillNavBarInset;

const _icons = [
  Icons.home,
  Icons.event,
  Icons.chat,
  Icons.people,
  Icons.settings,
  Icons.star,
  Icons.map,
  Icons.mail,
  Icons.photo,
  Icons.music_note,
  Icons.book,
  Icons.alarm,
];

List<AdaptiveNavigationItem> _items(int n) => [
  for (var i = 0; i < n; i++)
    AdaptiveNavigationItem(
      label: 'Item $i',
      icon: _icons[i],
      screen: Text('screen $i'),
    ),
];

void _window(WidgetTester tester, double width) {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Finder _pill() => find.descendant(
  of: find.byType(ScrollableBottomNavBar),
  matching: find.byWidgetPredicate(
    (w) => w is Material && w.shape is RoundedRectangleBorder,
  ),
);

Future<Rect> _barRect(WidgetTester tester, int count, double width) async {
  _window(tester, width);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        bottomNavigationBar: ScrollableBottomNavBar(
          style: NavigationStyle.floating,
          items: _items(count),
          currentIndex: 0,
          onIndexChanged: (_) {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return tester.getRect(_pill());
}

void main() {
  // The documented example: a bar with few destinations stays small.
  testWidgets('example: two destinations make a small centred pill', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final rect = await _barRect(tester, 2, 600);

    expect(rect.width, 2 * 84 + 2 * kPillNavBarInset);
    expect(rect.center.dx, 300);
    expect(rect.height, kPillNavBarHeight);
    expect(find.text('Item 0'), findsOneWidget);
    expect(find.text('Item 1'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('the pill grows with the destinations', (tester) async {
    final two = await _barRect(tester, 2, 600);
    final five = await _barRect(tester, 5, 600);
    expect(two.width, lessThan(five.width));
    expect(five.center.dx, 300);
  });

  testWidgets('glass hugs its destinations too', (tester) async {
    _window(tester, 600);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ScrollableBottomNavBar(
            style: NavigationStyle.glass,
            items: _items(2),
            currentIndex: 0,
            onIndexChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byType(BackdropFilter));
    expect(rect.width, 2 * 84 + 2 * kPillNavBarInset);
    expect(rect.center.dx, 300);
  });

  testWidgets('many destinations never pass the margins and still scroll', (
    tester,
  ) async {
    final rect = await _barRect(tester, 12, 400);
    expect(rect.left, kPillNavBarSideMargin);
    expect(rect.right, 400 - kPillNavBarSideMargin);

    final scroll = find.descendant(
      of: find.byType(ScrollableBottomNavBar),
      matching: find.byType(Scrollable),
    );
    expect(scroll, findsOneWidget);
    final position = tester.state<ScrollableState>(scroll).position;
    expect(position.maxScrollExtent, greaterThan(0));
    await tester.drag(scroll, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  group('the floating bar sits over the content', () {
    const bodyKey = Key('body');
    final list = ScrollController();
    var bodyPadding = -1.0;

    Widget app({
      bool visible = true,
      VoidCallback? onBodyTap,
      ValueChanged<int>? onIndexChanged,
      bool reduceMotion = false,
    }) => MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: child!,
      ),
      home: AdaptiveNavigationScaffold(
        navStyle: NavigationStyle.floating,
        bottomBarVisible: visible,
        currentIndex: 0,
        onIndexChanged: onIndexChanged ?? (_) {},
        floatingActionButton: FloatingActionButton(
          onPressed: () {},
          child: const Icon(Icons.add),
        ),
        items: [
          AdaptiveNavigationItem(
            label: 'Home',
            icon: Icons.home,
            screen: GestureDetector(
              key: bodyKey,
              onTap: onBodyTap,
              child: ColoredBox(
                color: Colors.red,
                child: Builder(
                  builder: (context) {
                    bodyPadding = MediaQuery.paddingOf(context).bottom;
                    return ListView.builder(
                      controller: list,
                      itemCount: 40,
                      itemBuilder: (_, i) =>
                          SizedBox(height: 50, child: Text('row $i')),
                    );
                  },
                ),
              ),
            ),
          ),
          const AdaptiveNavigationItem(
            label: 'Agenda',
            icon: Icons.event,
            screen: SizedBox.shrink(),
          ),
        ],
      ),
    );

    Future<void> pump(WidgetTester tester, {VoidCallback? onBodyTap}) async {
      await tester.pumpWidget(app(onBodyTap: onBodyTap));
      await tester.pumpAndSettle();
    }

    // Fails where the body stops above the slot: the strip around the pill
    // would be the scaffold's background, not the body.
    testWidgets('only the pill is drawn over the body', (tester) async {
      _window(tester, 400);
      var taps = 0;
      await pump(tester, onBodyTap: () => taps++);
      final pill = tester.getRect(_pill());

      expect(tester.getRect(find.byKey(bodyKey)).bottom, 800);
      await tester.tapAt(Offset(10, pill.center.dy));
      expect(taps, 1);

      final painted = find.descendant(
        of: find.byType(BottomBarSlot),
        matching: find.byWidgetPredicate(
          (w) => w is Material || w is ColoredBox || w is DecoratedBox,
        ),
      );
      expect(painted, findsWidgets);
      for (final element in painted.evaluate()) {
        final box = element.renderObject! as RenderBox;
        final rect = box.localToGlobal(Offset.zero) & box.size;
        expect(
          rect.width,
          lessThanOrEqualTo(pill.width),
          reason: '${element.widget.runtimeType} is wider than the pill',
        );
      }
    });

    testWidgets('the last row and the button scroll clear of the pill', (
      tester,
    ) async {
      _window(tester, 400);
      await pump(tester);
      list.jumpTo(list.position.maxScrollExtent);
      await tester.pumpAndSettle();
      final pill = tester.getRect(_pill());
      expect(
        tester.getRect(find.text('row 39')).bottom,
        lessThanOrEqualTo(pill.top),
      );
      expect(
        tester.getRect(find.byType(FloatingActionButton)).bottom,
        lessThanOrEqualTo(pill.top),
      );
    });

    // AdaptiveNavigationScaffold uses AppMotion.long: 150 ms per phase.
    const phase = Duration(milliseconds: 150);
    const quarter = Duration(milliseconds: 75);

    double pillOpacity(WidgetTester tester) => tester
        .widget<Opacity>(
          find
              .ancestor(
                of: find.byType(ScrollableBottomNavBar),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;

    testWidgets('hiding: the pill leaves first, then the space eases away', (
      tester,
    ) async {
      _window(tester, 400);
      final semantics = tester.ensureSemantics();
      final picked = <int>[];
      Widget build({bool visible = true}) =>
          app(visible: visible, onIndexChanged: picked.add);
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      final shown = tester.getRect(_pill());
      final reserved = bodyPadding;
      expect(reserved, greaterThanOrEqualTo(kPillNavBarHeight));
      expect(
        find.descendant(
          of: find.byType(BottomBarSlot),
          matching: find.byType(AnimatedSize),
        ),
        findsNothing,
      );

      await tester.pumpWidget(build(visible: false));
      // Phase 1: the pill moves, the content does not.
      await tester.pump(quarter);
      expect(bodyPadding, reserved);
      final first = tester.getRect(_pill());
      expect(first.width, shown.width);
      expect(first.top, greaterThan(shown.top));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getRect(_pill()).top, greaterThan(first.top));
      expect(bodyPadding, reserved);
      // Hiding: neither tappable nor read out.
      await tester.tapAt(Offset(first.center.dx, first.center.dy));
      expect(picked, isEmpty);
      expect(find.semantics.byLabel('Agenda'), findsNothing);

      // Phase 2: the pill is gone, the space shrinks gradually.
      await tester.pump(phase);
      expect(pillOpacity(tester), 0);
      expect(bodyPadding, greaterThan(0));
      expect(bodyPadding, lessThan(reserved));

      await tester.pumpAndSettle();
      expect(bodyPadding, 0);
      expect(find.byType(ScrollableBottomNavBar), findsNothing);
      expect(tester.getRect(find.byKey(bodyKey)).bottom, 800);
      semantics.dispose();
    });

    testWidgets('showing: the space comes back first, then the pill', (
      tester,
    ) async {
      _window(tester, 400);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final shown = tester.getRect(_pill());
      final reserved = bodyPadding;
      await tester.pumpWidget(app(visible: false));
      await tester.pumpAndSettle();

      await tester.pumpWidget(app());
      await tester.pump(quarter);
      expect(bodyPadding, greaterThan(0));
      expect(bodyPadding, lessThan(reserved));
      expect(pillOpacity(tester), 0);
      expect(find.semantics.byLabel('Agenda'), findsNothing);

      await tester.pump(phase);
      expect(bodyPadding, reserved);
      expect(pillOpacity(tester), greaterThan(0));
      expect(pillOpacity(tester), lessThan(1));
      expect(tester.getRect(_pill()).top, greaterThan(shown.top));

      await tester.pumpAndSettle();
      expect(tester.getRect(_pill()), shown);
      expect(bodyPadding, reserved);
      expect(find.semantics.byLabel('Agenda'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a list at its end eases down, never jumps', (tester) async {
      _window(tester, 400);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final reserved = bodyPadding;
      list.jumpTo(list.position.maxScrollExtent);
      await tester.pumpAndSettle();

      await tester.pumpWidget(app(visible: false));
      var last = tester.getRect(find.text('row 39')).bottom;
      var largest = 0.0;
      for (var frame = 0; frame < 30; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        final now = tester.getRect(find.text('row 39')).bottom;
        final step = (now - last).abs();
        if (step > largest) largest = step;
        last = now;
      }
      await tester.pumpAndSettle();
      expect(bodyPadding, 0);
      // One 60 Hz frame of a 150 ms ease: a few dp, far from the whole bar.
      expect(largest, lessThan(reserved / 4));
    });

    testWidgets('a flip midway reverses from where the pill is', (
      tester,
    ) async {
      _window(tester, 400);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final shown = tester.getRect(_pill());
      final reserved = bodyPadding;

      await tester.pumpWidget(app(visible: false));
      await tester.pump(quarter);
      final leaving = tester.getRect(_pill()).top;
      await tester.pumpWidget(app());
      await tester.pump(const Duration(milliseconds: 16));
      final back = tester.getRect(_pill()).top;
      expect(back, lessThan(leaving));
      expect((leaving - back).abs(), lessThan(shown.height / 2));
      expect(bodyPadding, reserved);
      await tester.pumpAndSettle();
      expect(tester.getRect(_pill()), shown);
    });

    testWidgets('with reduced motion the pill hides at once', (tester) async {
      _window(tester, 400);
      await tester.pumpWidget(app(reduceMotion: true));
      await tester.pumpAndSettle();
      await tester.pumpWidget(app(visible: false, reduceMotion: true));
      await tester.pump();
      expect(find.byType(ScrollableBottomNavBar), findsNothing);
      expect(bodyPadding, 0);
    });
  });

  testWidgets('the shell scaffold also runs the content behind the pill', (
    tester,
  ) async {
    _window(tester, 400);
    const shellKey = Key('shell');
    await tester.pumpWidget(
      MaterialApp(
        home: ShellNavigationScaffold(
          navigationShell: const SizedBox.expand(key: shellKey),
          items: _items(2),
          currentIndex: 0,
          onIndexChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(shellKey)).bottom, 800);
    expect(tester.getRect(_pill()).width, 2 * 84 + 2 * kPillNavBarInset);
  });
}
