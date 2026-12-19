import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

const _builders = {'light': AppTheme.light, 'dark': AppTheme.dark};

const dialogSizes = <Size>[
  Size(360, 640),
  Size(640, 360),
  Size(360, 800),
  Size(800, 360),
  Size(480, 600),
  Size(600, 480),
  Size(800, 1280),
  Size(1280, 800),
  Size(900, 1700),
  Size(1700, 900),
];

final _first = DateTime(2026);
final _last = DateTime(2027, 12, 31);
final _day = DateTime(2026, 6, 15);
final _range = DateTimeRange(start: _day, end: DateTime(2026, 6, 20));
const _time = TimeOfDay(hour: 9, minute: 30);

Future<Object?> _date(BuildContext context, DatePickerEntryMode mode) =>
    showDatePicker(
      context: context,
      initialDate: _day,
      currentDate: _day,
      firstDate: _first,
      lastDate: _last,
      initialEntryMode: mode,
    );

Future<Object?> _clock(BuildContext context, TimePickerEntryMode mode) =>
    showTimePicker(
      context: context,
      initialTime: _time,
      initialEntryMode: mode,
    );

Future<Object?> _dates(BuildContext context, DatePickerEntryMode mode) =>
    showDateRangePicker(
      context: context,
      initialDateRange: _range,
      currentDate: _day,
      firstDate: _first,
      lastDate: _last,
      initialEntryMode: mode,
    );

Future<Object?> _show(BuildContext context, Widget dialog) =>
    showDialog<Object?>(context: context, builder: (_) => dialog);

final pickers = <String, Future<Object?> Function(BuildContext)>{
  'date calendar': (c) => _date(c, DatePickerEntryMode.calendar),
  'date input': (c) => _date(c, DatePickerEntryMode.input),
  'time dial': (c) => _clock(c, TimePickerEntryMode.dial),
  'time input': (c) => _clock(c, TimePickerEntryMode.input),
  'range calendar': (c) => _dates(c, DatePickerEntryMode.calendar),
  'range input': (c) => _dates(c, DatePickerEntryMode.input),
};

final _dialogs = <String, Future<Object?> Function(BuildContext)>{
  ...pickers,
  'alert': (c) => _show(
    c,
    AlertDialog(
      title: const Text('Title'),
      content: Text('long content ' * 40),
      actions: [TextButton(onPressed: () {}, child: const Text('OK'))],
    ),
  ),
  'simple': (c) => _show(
    c,
    SimpleDialog(
      title: const Text('Title'),
      children: [SimpleDialogOption(child: Text('long option ' * 20))],
    ),
  ),
  'full screen': (c) =>
      _show(c, const Dialog.fullscreen(child: SizedBox.expand())),
};

/// What one opening of a dialog rendered: its surface and the layout errors.
typedef DialogRender = ({Size size, Set<String> errors});

/// Opens a dialog on a window of [window] dp and measures it. [wrap] lets a
/// caller capture the whole window.
Future<DialogRender> openDialog(
  WidgetTester tester, {
  required ThemeData theme,
  required Size window,
  required double textScale,
  required Future<Object?> Function(BuildContext) open,
  Widget Function(Widget)? wrap,
  void Function(Object?)? onClosed,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = window;
  addTearDown(tester.view.reset);
  final errors = <String>{};
  final previous = FlutterError.onError;
  FlutterError.onError = (details) =>
      errors.add(details.exceptionAsString().split('\n').first);
  try {
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        theme: theme,
        debugShowCheckedModeBanner: false,
        builder: (context, child) {
          final app = MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          );
          return wrap?.call(app) ?? app;
        },
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final result = await open(context);
                onClosed?.call(result);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  } finally {
    FlutterError.onError = previous;
  }
  final surface = find.descendant(
    of: find.byWidgetPredicate((widget) => widget is Dialog),
    matching: find.byType(Material),
  );
  return (size: tester.getSize(surface.first), errors: errors);
}

void main() {
  for (final MapEntry(key: name, value: build) in _builders.entries) {
    group(name, () {
      test('dialogs are 280 to 560 dp wide', () {
        expect(
          build().dialogTheme.constraints,
          const BoxConstraints(minWidth: 280, maxWidth: 560),
        );
      });

      for (final window in dialogSizes) {
        for (final scale in [1.0, 2.0]) {
          for (final MapEntry(key: kind, value: open) in _dialogs.entries) {
            final label =
                '$kind at ${window.width.toInt()}x${window.height.toInt()}'
                ', text ${scale.toInt()}x';
            testWidgets(label, (tester) async {
              final theme = build();
              // Some pickers overflow at 2x text with the test font even
              // unconstrained, so the capped dialog is compared with that.
              final free = await openDialog(
                tester,
                theme: theme.copyWith(dialogTheme: const DialogThemeData()),
                window: window,
                textScale: scale,
                open: open,
              );
              final capped = await openDialog(
                tester,
                theme: theme,
                window: window,
                textScale: scale,
                open: open,
              );

              expect(capped.errors.difference(free.errors), isEmpty);
              if (scale == 1) expect(capped.errors, isEmpty);
              expect(
                capped.size.width,
                kind == 'full screen'
                    ? window.width
                    : math.min(free.size.width, 560),
              );
            });
          }
        }
      }

      for (final window in const [Size(800, 360), Size(1280, 800)]) {
        final label = '${window.width.toInt()}x${window.height.toInt()}';

        testWidgets('capped range picker returns the days at $label', (
          tester,
        ) async {
          Object? result;
          await openDialog(
            tester,
            theme: build(),
            window: window,
            textScale: 1,
            open: pickers['range calendar']!,
            onClosed: (value) => result = value,
          );
          // On a short window the days start below the fold.
          for (final day in ['22', '25']) {
            await tester.ensureVisible(find.text(day).first);
            await tester.pumpAndSettle();
            await tester.tap(find.text(day).first);
            await tester.pumpAndSettle();
          }
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();

          expect(
            result,
            DateTimeRange(
              start: DateTime(2026, 6, 22),
              end: DateTime(2026, 6, 25),
            ),
          );
        });

        testWidgets('tapping beside the range picker closes it at $label', (
          tester,
        ) async {
          var closed = false;
          await openDialog(
            tester,
            theme: build(),
            window: window,
            textScale: 1,
            open: pickers['range calendar']!,
            onClosed: (_) => closed = true,
          );
          await tester.tapAt(Offset(20, window.height / 2));
          await tester.pumpAndSettle();

          expect(closed, isTrue);
          expect(find.byType(DateRangePickerDialog), findsNothing);
        });
      }
    });
  }
}
