import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

void main() {
  late TopBannerController controller;
  setUp(() => controller = TopBannerController());

  Future<void> pump(
    WidgetTester tester, {
    bool reducedMotion = false,
    bool screenReader = false,
  }) => tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: reducedMotion,
          accessibleNavigation: screenReader,
        ),
        child: TopBannerHost(
          controller: controller,
          closeLabel: 'Fechar',
          child: child!,
        ),
      ),
      home: const Scaffold(body: TextField(autofocus: true)),
    ),
  );

  testWidgets('shows one at a time, in order, then times out', (tester) async {
    await pump(tester);
    controller
      ..show(const TopBannerMessage(title: 'first'))
      ..show(const TopBannerMessage(title: 'second'));
    await tester.pumpAndSettle();
    expect(find.text('first'), findsOneWidget);
    expect(find.text('second'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('second'), findsNothing);
  });

  testWidgets('keeps the focus, is named, and closes by button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    await tester.pump();
    final focus = FocusManager.instance.primaryFocus;
    controller.show(const TopBannerMessage(title: 'news', body: 'detail'));
    await tester.pumpAndSettle();

    expect(FocusManager.instance.primaryFocus, focus);
    expect(find.bySemanticsLabel(RegExp('Fechar')), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('news'), findsNothing);
    semantics.dispose();
  });

  testWidgets('a tap opens and closes it; a swipe up closes it', (
    tester,
  ) async {
    var opened = 0;
    await pump(tester);
    controller.show(TopBannerMessage(title: 'open me', onTap: () => opened++));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open me'));
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(find.text('open me'), findsNothing);

    controller.show(const TopBannerMessage(title: 'swipe me'));
    await tester.pumpAndSettle();
    await tester.fling(find.text('swipe me'), const Offset(0, -100), 800);
    await tester.pumpAndSettle();
    expect(find.text('swipe me'), findsNothing);
  });

  testWidgets('floats away from the edges, narrower on wide windows', (
    tester,
  ) async {
    for (final (width, expected) in [(400.0, 360.0), (1200.0, 440.0)]) {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester);
      final message = TopBannerMessage(title: 'floating $width');
      controller.show(message);
      await tester.pumpAndSettle();

      final surface = tester.getRect(
        find
            .ancestor(
              of: find.text('floating $width'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(surface.top, kTopBannerTopMargin);
      expect(
        tester.getSize(find.byType(Row).last).width,
        lessThanOrEqualTo(expected),
      );
      expect(surface.center.dx, width / 2);
      controller.dismiss(message);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a newer result replaces the old one and keeps the notices', (
    tester,
  ) async {
    await pump(tester);
    controller
      ..show(const TopBannerMessage(title: 'notice'))
      ..show(const TopBannerMessage(title: 'saved', transient: true))
      ..show(const TopBannerMessage(title: 'copied', transient: true));
    await tester.pumpAndSettle();
    expect(find.text('copied'), findsOneWidget);
    expect(find.text('saved'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('notice'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('the action runs once and closes the banner', (tester) async {
    var undone = 0;
    await pump(tester);
    controller.show(
      TopBannerMessage(
        title: 'moved',
        actionLabel: 'Desfazer',
        onAction: () => undone++,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();

    expect(undone, 1);
    expect(find.text('moved'), findsNothing);
  });

  for (final (name, theme) in [
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    test('every tone keeps 4.5:1 for its text ($name)', () {
      final scheme = theme.colorScheme;
      final status = theme.extension<StatusColors>()!;
      for (final (background, foreground) in [
        (scheme.surfaceContainerHigh, scheme.onSurface),
        (status.success, status.onSuccess),
        (status.warning, status.onWarning),
        (scheme.errorContainer, scheme.onErrorContainer),
      ]) {
        final a = background.computeLuminance() + 0.05;
        final b = foreground.computeLuminance() + 0.05;
        expect(a > b ? a / b : b / a, greaterThanOrEqualTo(4.5));
      }
    });
  }

  testWidgets('does not slide with reduced motion', (tester) async {
    await pump(tester, reducedMotion: true);
    controller.show(const TopBannerMessage(title: 'still'));
    await tester.pump();
    final first = tester.getTopLeft(find.text('still'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getTopLeft(find.text('still')), first);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('stays while a screen reader is in use', (tester) async {
    await pump(tester, screenReader: true);
    controller.show(const TopBannerMessage(title: 'wait'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('wait'), findsOneWidget);
  });

  group('topOffset', () {
    Future<double> bannerTop(WidgetTester tester, {double? topOffset}) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(padding: const EdgeInsets.only(top: 24)),
            child: topOffset == null
                ? TopBannerHost(
                    controller: controller,
                    closeLabel: 'Fechar',
                    child: child!,
                  )
                : TopBannerHost(
                    controller: controller,
                    closeLabel: 'Fechar',
                    topOffset: topOffset,
                    child: child!,
                  ),
          ),
          home: const Scaffold(body: SizedBox.expand()),
        ),
      );
      controller.show(const TopBannerMessage(title: 'news'));
      await tester.pumpAndSettle();
      final banner = find.ancestor(
        of: find.text('news'),
        matching: find.byType(Material),
      );
      return tester.getTopLeft(banner.last).dy;
    }

    testWidgets('default keeps the banner at the status bar plus 16', (
      tester,
    ) async {
      expect(await bannerTop(tester), 24 + kTopBannerTopMargin);
    });

    testWidgets('pushes the banner at least topOffset below the top', (
      tester,
    ) async {
      expect(await bannerTop(tester, topOffset: 72), greaterThanOrEqualTo(72));
      expect(tester.getTopLeft(find.text('news')).dy, greaterThan(72));
    });
  });
}
