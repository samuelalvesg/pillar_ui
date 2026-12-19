import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

const _seeds = <Color>[
  AppColors.primary,
  Color(0xFF6750A4),
  Color(0xFFFF0000),
  Color(0xFFFFEB3B),
  Color(0xFF00C853),
  Color(0xFF000000),
];

const _builders = {'light': AppTheme.light, 'dark': AppTheme.dark};

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

Future<void> _pump(
  WidgetTester tester,
  ThemeData theme,
  List<Widget> Function(BuildContext) children,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: Builder(
          builder: (context) => Column(children: children(context)),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Material _surface(WidgetTester tester, String label) => tester.widget(
  find.ancestor(of: find.text(label), matching: find.byType(Material)).first,
);

Color _labelColor(WidgetTester tester, String label) =>
    DefaultTextStyle.of(tester.element(find.text(label))).style.color!;

Color? _iconColor(WidgetTester tester, IconData icon) =>
    IconTheme.of(tester.element(find.byIcon(icon))).color;

List<Widget> _destructive(BuildContext context, VoidCallback? onPressed) => [
  FilledButton.icon(
    style: DestructiveButtonStyle.filled(context),
    onPressed: onPressed,
    icon: const Icon(Icons.delete),
    label: const Text('filled'),
  ),
  TextButton.icon(
    style: DestructiveButtonStyle.text(context),
    onPressed: onPressed,
    icon: const Icon(Icons.logout),
    label: const Text('text'),
  ),
  OutlinedButton.icon(
    style: DestructiveButtonStyle.outlined(context),
    onPressed: onPressed,
    icon: const Icon(Icons.link_off),
    label: const Text('outlined'),
  ),
];

void main() {
  for (final MapEntry(key: name, value: build) in _builders.entries) {
    group(name, () {
      testWidgets('destructive styles take the error colours', (tester) async {
        final theme = build();
        final scheme = theme.colorScheme;
        await _pump(tester, theme, (c) => _destructive(c, () {}));

        expect(_surface(tester, 'filled').color, scheme.error);
        expect(_labelColor(tester, 'filled'), scheme.onError);
        expect(_iconColor(tester, Icons.delete), scheme.onError);
        expect(_labelColor(tester, 'text'), scheme.error);
        expect(_iconColor(tester, Icons.logout), scheme.error);
        expect(_labelColor(tester, 'outlined'), scheme.error);
        expect(_iconColor(tester, Icons.link_off), scheme.error);
        final outline = _surface(tester, 'outlined').shape! as StadiumBorder;
        expect(outline.side.color, scheme.error);
      });

      testWidgets('disabled destructive buttons look like any disabled one', (
        tester,
      ) async {
        await _pump(
          tester,
          build(),
          (c) => [
            ..._destructive(c, null),
            const FilledButton(onPressed: null, child: Text('plain filled')),
            const TextButton(onPressed: null, child: Text('plain text')),
            const OutlinedButton(
              onPressed: null,
              child: Text('plain outlined'),
            ),
          ],
        );

        for (final label in ['filled', 'text', 'outlined']) {
          final destructive = _surface(tester, label);
          final plain = _surface(tester, 'plain $label');
          expect(destructive.color, plain.color, reason: label);
          expect(destructive.shape, plain.shape, reason: label);
          expect(
            _labelColor(tester, label),
            _labelColor(tester, 'plain $label'),
            reason: label,
          );
        }
      });

      testWidgets('every button is a pill', (tester) async {
        await _pump(
          tester,
          build(),
          (_) => [
            FilledButton(onPressed: () {}, child: const Text('filled')),
            FilledButton.tonal(onPressed: () {}, child: const Text('tonal')),
            OutlinedButton(onPressed: () {}, child: const Text('outlined')),
            TextButton(onPressed: () {}, child: const Text('text')),
            ElevatedButton(onPressed: () {}, child: const Text('elevated')),
          ],
        );

        for (final label in [
          'filled',
          'tonal',
          'outlined',
          'text',
          'elevated',
        ]) {
          expect(_surface(tester, label).shape, isA<StadiumBorder>());
        }
      });

      testWidgets('floating buttons are pills in the brand container pair', (
        tester,
      ) async {
        final theme = build();
        final scheme = theme.colorScheme;
        expect(theme.floatingActionButtonTheme.shape, const StadiumBorder());
        await _pump(
          tester,
          theme,
          (_) => [
            FloatingActionButton(
              heroTag: null,
              onPressed: () {},
              child: const Text('regular'),
            ),
            FloatingActionButton.small(
              heroTag: null,
              onPressed: () {},
              child: const Text('small'),
            ),
            FloatingActionButton.large(
              heroTag: null,
              onPressed: () {},
              child: const Text('large'),
            ),
            FloatingActionButton.extended(
              heroTag: null,
              onPressed: () {},
              label: const Text('extended'),
            ),
          ],
        );

        for (final label in ['regular', 'small', 'large', 'extended']) {
          final material = _surface(tester, label);
          expect(material.shape, const StadiumBorder(), reason: label);
          expect(material.color, scheme.primaryContainer, reason: label);
          expect(_labelColor(tester, label), scheme.onPrimaryContainer);
        }
      });

      for (final seed in _seeds) {
        testWidgets('labels keep 4.5:1 with seed $seed', (tester) async {
          final theme = build(seedColor: seed);
          final scheme = theme.colorScheme;
          await _pump(
            tester,
            theme,
            (c) => [
              ..._destructive(c, () {}),
              FilledButton(onPressed: () {}, child: const Text('primary')),
              FilledButton.tonal(onPressed: () {}, child: const Text('tonal')),
              FloatingActionButton.extended(
                onPressed: () {},
                label: const Text('fab'),
              ),
            ],
          );

          for (final label in ['filled', 'primary', 'tonal', 'fab']) {
            expect(
              _contrast(
                _labelColor(tester, label),
                _surface(tester, label).color!,
              ),
              greaterThanOrEqualTo(4.5),
              reason: label,
            );
          }
          // Text and outlined buttons are transparent: check them on the page,
          // card and dialog surfaces.
          for (final label in ['text', 'outlined']) {
            for (final background in [
              scheme.surface,
              scheme.surfaceContainer,
              scheme.surfaceContainerHigh,
            ]) {
              expect(
                _contrast(_labelColor(tester, label), background),
                greaterThanOrEqualTo(4.5),
                reason: '$label on $background',
              );
            }
          }
        });
      }

      testWidgets(
        'touch targets are at least 48 dp',
        (tester) async {
          await _pump(
            tester,
            build(),
            (c) => [
              ..._destructive(c, () {}),
              FilledButton.tonal(onPressed: () {}, child: const Text('tonal')),
              FloatingActionButton.small(
                heroTag: null,
                tooltip: 'small',
                onPressed: () {},
                child: const Icon(Icons.add),
              ),
              FloatingActionButton.extended(
                heroTag: null,
                onPressed: () {},
                label: const Text('extended'),
              ),
            ],
          );

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
        }),
      );
    });
  }
}
