/// File: test/src/layouts/nav_hide_scroll_test.dart
/// Module: pillar_ui layouts
/// Description: hiding and showing the floating bar changes the body's bottom
///   padding, and with it the scroll metrics. These tests pin what a consumer
///   can rely on: the change is gradual, it never looks like a user drag, and
///   hide-on-scroll logic keyed to drags does not trigger itself.
/// Dependencies: flutter_test, pillar_ui.
/// Assumptions: device pixel ratio 1; the body has no app bar, so the
///   viewport is the window height.
/// Edge Cases: a body shorter than the viewport, and one longer by less than
///   the bar (hiding the bar makes it fit, so the list must move).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

/// Hides the bar on a user drag toward the end, shows it on one toward the
/// start; anything that is not a drag (metrics, programmatic scrolls) is
/// ignored, as the README tells consumers to do.
class _Host extends StatefulWidget {
  const _Host({
    super.key,
    required this.contentHeight,
    required this.controller,
    required this.log,
  });

  final double contentHeight;
  final ScrollController controller;
  final _Log log;

  @override
  State<_Host> createState() => _HostState();
}

class _Log {
  final notifications = <ScrollNotification>[];
  final pixels = <double>[];
  var toggles = 0;
  var padding = -1.0;

  Iterable<ScrollUpdateNotification> get drags => notifications
      .whereType<ScrollUpdateNotification>()
      .where((n) => n.dragDetails != null);

  Iterable<UserScrollNotification> get userScrolls =>
      notifications.whereType<UserScrollNotification>();
}

class _HostState extends State<_Host> {
  var visible = true;

  void _set(bool value) {
    if (value == visible) return;
    widget.log.toggles++;
    setState(() => visible = value);
  }

  bool _onScroll(ScrollNotification n) {
    widget.log.notifications.add(n);
    widget.log.pixels.add(n.metrics.pixels);
    if (n is ScrollUpdateNotification && n.dragDetails != null) {
      final delta = n.scrollDelta ?? 0;
      if (delta > 0) _set(false);
      if (delta < 0) _set(true);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: AdaptiveNavigationScaffold(
      navStyle: NavigationStyle.floating,
      bottomBarVisible: visible,
      currentIndex: 0,
      onIndexChanged: (_) {},
      items: [
        AdaptiveNavigationItem(
          label: 'Read',
          icon: Icons.book,
          screen: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: Builder(
              builder: (context) {
                widget.log.padding = MediaQuery.paddingOf(context).bottom;
                return ListView(
                  controller: widget.controller,
                  children: [
                    SizedBox(
                      height: widget.contentHeight,
                      child: const Text('chapter'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const AdaptiveNavigationItem(
          label: 'Search',
          icon: Icons.search,
          screen: SizedBox.shrink(),
        ),
      ],
    ),
  );
}

void main() {
  const frame = Duration(milliseconds: 16);
  const window = Size(400, 800);

  void size(WidgetTester tester) {
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// The bar's reserved bottom space, measured once with any content.
  Future<double> reservedSpace(WidgetTester tester) async {
    final log = _Log();
    await tester.pumpWidget(
      _Host(contentHeight: 10, controller: ScrollController(), log: log),
    );
    await tester.pumpAndSettle();
    return log.padding;
  }

  /// Flips visibility from outside (as an app would on a timer or a tap) and
  /// records the largest per-frame move of the list.
  Future<double> flip(
    WidgetTester tester,
    GlobalKey<_HostState> key,
    bool visible,
    _Log log,
  ) async {
    key.currentState!._set(visible);
    var last = tester.getRect(find.text('chapter')).top;
    var largest = 0.0;
    for (var i = 0; i < 30; i++) {
      await tester.pump(frame);
      final now = tester.getRect(find.text('chapter')).top;
      if ((now - last).abs() > largest) largest = (now - last).abs();
      last = now;
    }
    await tester.pumpAndSettle();
    return largest;
  }

  for (final (name, overflowOfBar) in [
    ('shorter than the viewport', -1.0),
    ('longer than the viewport by half the bar', 0.5),
  ]) {
    testWidgets('$name: hide and show never look like a drag and move the '
        'list gradually', (tester) async {
      size(tester);
      final reserved = await reservedSpace(tester);
      final content = overflowOfBar < 0
          ? window.height / 2
          : window.height - reserved + reserved * overflowOfBar;
      final key = GlobalKey<_HostState>();
      final controller = ScrollController();
      final log = _Log();
      await tester.pumpWidget(
        _Host(
          key: key,
          contentHeight: content,
          controller: controller,
          log: log,
        ),
      );
      await tester.pumpAndSettle();
      // Read-aloud style: the app scrolls to the end by itself.
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      log.notifications.clear();

      final before = controller.offset;
      final hideStep = await flip(tester, key, false, log);
      expect(log.padding, 0);
      if (overflowOfBar > 0) {
        // The chapter now fits: the list had to move, and it eased there.
        expect(before, greaterThan(0));
        expect(controller.offset, 0);
        expect(hideStep, greaterThan(0));
      }
      final showStep = await flip(tester, key, true, log);
      expect(log.padding, reserved);

      expect(log.drags, isEmpty);
      expect(log.userScrolls, isEmpty);
      expect(log.toggles, 2, reason: 'only the two flips from outside');
      expect(hideStep, lessThan(reserved / 4));
      expect(showStep, lessThan(reserved / 4));
    });
  }

  testWidgets('a hide, show, hide cycle driven by drags does not trigger '
      'itself', (tester) async {
    size(tester);
    final controller = ScrollController();
    final log = _Log();
    await tester.pumpWidget(
      _Host(contentHeight: window.height * 2, controller: controller, log: log),
    );
    await tester.pumpAndSettle();
    final list = find.byType(ListView);

    await tester.drag(list, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(log.toggles, 1, reason: 'the drag toward the end hides');
    expect(find.byType(ScrollableBottomNavBar), findsNothing);

    await tester.drag(list, const Offset(0, 200));
    await tester.pumpAndSettle();
    expect(log.toggles, 2, reason: 'the drag toward the start shows');
    expect(find.byType(ScrollableBottomNavBar), findsOneWidget);

    await tester.drag(list, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(log.toggles, 3, reason: 'the second drag hides again');
    expect(find.byType(ScrollableBottomNavBar), findsNothing);

    // Nothing else flips it once the drags stop.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(log.toggles, 3);
  });
}
