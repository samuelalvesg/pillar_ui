/// File: deferred_widget_test.dart
/// Module: pillar_ui / widgets
/// Description: `DeferredWidget` shows an error with retry when the loader
///   throws, never calls `builder` then, and re-runs the loader on retry.
/// Dependencies: pillar_ui, flutter_test
/// Assumptions: the texts come from the caller.
/// Edge Cases: a loader that fails once and then succeeds.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pillar_ui/pillar_ui.dart';

void main() {
  group('DeferredWidget', () {
    testWidgets('a failing loader shows the error and retry, not builder', (
      tester,
    ) async {
      var builderCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: DeferredWidget(
            loader: () async => throw StateError('load failed'),
            builder: () {
              builderCalls++;
              return const Text('loaded');
            },
            loadingLabel: 'Loading',
            errorMessage: 'Could not load',
            retryLabel: 'Try again',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ErrorContainerWidget), findsOneWidget);
      expect(find.text('Could not load'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(builderCalls, 0);
      expect(find.text('loaded'), findsNothing);
    });

    testWidgets('retry runs the loader again and builds on success', (
      tester,
    ) async {
      var loaderCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: DeferredWidget(
            loader: () async {
              loaderCalls++;
              if (loaderCalls == 1) throw StateError('first try fails');
            },
            builder: () => const Text('loaded'),
            loadingLabel: 'Loading',
            errorMessage: 'Could not load',
            retryLabel: 'Try again',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(loaderCalls, 1);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(loaderCalls, 2);
      expect(find.text('loaded'), findsOneWidget);
      expect(find.byType(ErrorContainerWidget), findsNothing);
    });

    testWidgets('while loading it shows the labelled spinner', (tester) async {
      final handle = tester.ensureSemantics();
      final never = Future<void>.delayed(const Duration(days: 1));
      await tester.pumpWidget(
        MaterialApp(
          home: DeferredWidget(
            loader: () => never,
            builder: () => const Text('loaded'),
            loadingLabel: 'Loading',
            errorMessage: 'Could not load',
            retryLabel: 'Try again',
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      handle.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(days: 2));
    });
  });
}
