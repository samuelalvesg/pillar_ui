import 'package:material_ui/material_ui.dart';

/// Styles for actions that destroy something (delete, leave, disconnect), on
/// `ColorScheme.error`/`onError`. Pass one as the `style` of the button; the
/// disabled state stays the Material one.
///
/// ```dart
/// FilledButton(
///   style: DestructiveButtonStyle.filled(context),
///   onPressed: delete,
///   child: const Text('Excluir'),
/// )
/// ```
abstract final class DestructiveButtonStyle {
  /// For `FilledButton`: the confirmation of a destructive action.
  static ButtonStyle filled(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // `styleFrom(backgroundColor:)` alone would paint the disabled button too.
    return FilledButton.styleFrom(
      foregroundColor: scheme.onError,
    ).copyWith(backgroundColor: _whenEnabled(scheme.error));
  }

  /// For `TextButton`.
  static ButtonStyle text(BuildContext context) => TextButton.styleFrom(
    foregroundColor: Theme.of(context).colorScheme.error,
  );

  /// For `OutlinedButton`.
  static ButtonStyle outlined(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return OutlinedButton.styleFrom(
      foregroundColor: error,
    ).copyWith(side: _whenEnabled(BorderSide(color: error)));
  }

  /// `null` while disabled, so that the button falls back to its default.
  static WidgetStateProperty<T?> _whenEnabled<T>(T value) =>
      WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) ? null : value,
      );
}
