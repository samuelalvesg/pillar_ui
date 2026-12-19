import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';
import 'package:pillar_ui/src/layouts/navigation_chrome.dart'
    show RailEdgeShadow;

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
    TextDirection direction = TextDirection.ltr,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: direction,
          child: AdaptiveNavigationScaffold(
            items: items,
            currentIndex: 0,
            onIndexChanged: onChanged ?? (_) {},
            navStyle: style,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('docked spans the window', (tester) async {
    await pump(tester, NavigationStyle.docked);
    expect(tester.getSize(find.byType(ScrollableBottomNavBar)).width, 400);
    expect(find.text('Agenda'), findsOneWidget);
    final bar = tester.getRect(find.byType(ScrollableBottomNavBar));
    expect(bar.bottom, 800);
  });

  testWidgets('floating bar is a low centred pill with labels and tap '
      'targets', (tester) async {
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
        (w) => w is Material && w.shape != null && w.elevation == 3,
      ),
    );
    final rect = tester.getRect(surface);
    expect(rect.center.dx, 200);
    expect(rect.width, lessThan(400 - 2 * kPillNavBarSideMargin));
    expect(rect.bottom, 800 - kPillNavBarBottomMargin);
    expect(rect.height, kPillNavBarHeight);
    expect(kPillNavBarHeight, 48);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    await tester.tap(find.text('Agenda'));
    expect(selected, 1);
    semantics.dispose();
  });

  Finder railSurface() => find.ancestor(
    of: find.byType(NavigationRail),
    matching: find.byWidgetPredicate(
      (w) => w is Material && w.shape is RoundedRectangleBorder,
    ),
  );

  testWidgets('floating rail is attached to the window edge, square and '
      'without a border', (tester) async {
    await pump(tester, NavigationStyle.floating, width: 1200);

    final rect = tester.getRect(railSurface());
    expect(rect.left, 0);
    expect(rect.top, 0);
    expect(rect.bottom, 800);
    final rail = tester.getRect(find.byType(NavigationRail));
    expect(rail.top, kFloatingRailInset);
    expect(rail.bottom, 800 - kFloatingRailInset);

    final material = tester.widget<Material>(railSurface());
    final shape = material.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.zero);
    expect(shape.side, BorderSide.none);
    expect(material.elevation, 0);
    expect(
      material.color,
      Theme.of(tester.element(railSurface())).colorScheme.surfaceContainer,
    );
    expect(find.byType(VerticalDivider), findsNothing);
    expect(
      tester
          .widget<NavigationRail>(find.byType(NavigationRail))
          .backgroundColor,
      Colors.transparent,
    );
    expect(tester.takeException(), isNull);
  });

  Finder edgeShadow() => find.byType(RailEdgeShadow);

  testWidgets('floating rail touches the content, shaded at its leading '
      'edge', (tester) async {
    await pump(tester, NavigationStyle.floating, width: 1200);
    final surface = tester.getRect(railSurface());
    final content = tester.getRect(find.text('h'));
    final stack = tester.getRect(
      find.ancestor(of: find.text('h'), matching: find.byType(Stack)).last,
    );
    expect(stack.left, surface.right, reason: 'no gap beside the rail');
    expect(content.left, greaterThanOrEqualTo(surface.right));

    final shade = tester.getRect(edgeShadow());
    expect(shade.left, surface.right);
    expect(shade.width, kFloatingRailShadowWidth);
    expect(shade.height, 800);
    final gradient =
        (tester
                        .widget<DecoratedBox>(
                          find.descendant(
                            of: edgeShadow(),
                            matching: find.byType(DecoratedBox),
                          ),
                        )
                        .decoration
                    as BoxDecoration)
                .gradient!
            as LinearGradient;
    expect(gradient.colors.first.a, kFloatingRailShadowOpacityLight);
    expect(gradient.colors.last.a, 0);
    expect(gradient.begin, AlignmentDirectional.centerStart);
    expect(
      find.ancestor(of: edgeShadow(), matching: find.byType(IgnorePointer)),
      findsWidgets,
    );
    expect(
      find.ancestor(of: edgeShadow(), matching: find.byType(ExcludeSemantics)),
      findsWidgets,
    );
  });

  testWidgets('the shade is darker on a dark theme', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: AdaptiveNavigationScaffold(
          items: items,
          currentIndex: 0,
          onIndexChanged: (_) {},
          navStyle: NavigationStyle.floating,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: edgeShadow(), matching: find.byType(DecoratedBox)),
    );
    final gradient = (box.decoration as BoxDecoration).gradient!;
    expect(gradient.colors.first.a, kFloatingRailShadowOpacityDark);
    expect(
      kFloatingRailShadowOpacityDark,
      greaterThan(kFloatingRailShadowOpacityLight),
    );
  });

  testWidgets('no shade with the bar, the docked rail or the glass rail', (
    tester,
  ) async {
    await pump(tester, NavigationStyle.floating);
    // Kept mounted with the bar, fully transparent, so it fades with the rail.
    final fade = tester.widget<AnimatedOpacity>(
      find.ancestor(of: edgeShadow(), matching: find.byType(AnimatedOpacity)),
    );
    expect(fade.opacity, 0);
    await pump(tester, NavigationStyle.docked, width: 1200);
    expect(edgeShadow(), findsNothing);
    await pump(tester, NavigationStyle.glass, width: 1200);
    expect(edgeShadow(), findsNothing);
  });

  testWidgets('right to left: the rail sits on the right edge, the shade on '
      'the content just left of it', (tester) async {
    await pump(
      tester,
      NavigationStyle.floating,
      width: 1200,
      direction: TextDirection.rtl,
    );
    final surface = tester.getRect(railSurface());
    expect(surface.right, 1200);
    expect(tester.getRect(edgeShadow()).right, surface.left);
  });
}
