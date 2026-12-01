import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Modifier key of the "jump to destination N" shortcuts.
enum NavigationShortcutModifier {
  /// Alt+1 .. Alt+9. Works inside browsers, which keep Ctrl+digit for their
  /// own tabs. Not usable on macOS, where Option+digit types symbols in text
  /// fields.
  alt,

  /// Ctrl+1 .. Ctrl+9. The desktop-app convention.
  control,
}

/// The modifier used when the app does not choose one: [NavigationShortcutModifier.control]
/// on macOS (Option+digit types symbols in text fields, also in a browser
/// running on a Mac), [NavigationShortcutModifier.alt] everywhere else.
NavigationShortcutModifier defaultNavigationShortcutModifier() =>
    defaultTargetPlatform == TargetPlatform.macOS
    ? NavigationShortcutModifier.control
    : NavigationShortcutModifier.alt;

/// Keyboard navigation of the shell: Alt+] / Alt+[ on web (browsers keep
/// Alt+Arrow for history and Ctrl+Tab for tabs), Alt+Right / Alt+Left or
/// Ctrl+Tab / Ctrl+Shift+Tab on native platforms, cycle through the
/// destinations (wrapping), and `modifier`+1..9 jump straight to one.
/// Also gives the shell a reading-order focus group, so Tab walks the visible
/// screen top to bottom and then the navigation.
///
/// Focus held inside a screen that is being hidden would be lost; after a
/// shortcut the shell's own scope takes it, which keeps the shortcuts working
/// (key events only reach shortcuts above a focused node) and makes the next
/// Tab press start from the newly shown screen.
class NavShortcuts extends StatefulWidget {
  const NavShortcuts({
    super.key,
    required this.enabled,
    required this.modifier,
    required this.currentIndex,
    required this.itemCount,
    required this.onIndexChanged,
    required this.child,
    this.isWeb = kIsWeb,
  });

  final bool enabled;

  /// `null` follows [defaultNavigationShortcutModifier].
  final NavigationShortcutModifier? modifier;
  final int currentIndex;
  final int itemCount;
  final ValueChanged<int> onIndexChanged;
  final Widget child;

  /// Whether the target is a browser. `kIsWeb` is a compile-time constant, so
  /// tests pass the value here to exercise both key maps on the Dart VM.
  final bool isWeb;

  @override
  State<NavShortcuts> createState() => NavShortcutsState();
}

class NavShortcutsState extends State<NavShortcuts> {
  static const _digits = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
  ];

  final _scope = FocusScopeNode(debugLabel: 'NavShortcuts');

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  void _select(int index) {
    _scope.requestFocus();
    widget.onIndexChanged(index);
  }

  /// Browsers own Alt+Left / Alt+Right (history Back / Forward) and
  /// Ctrl+Tab (tab switch), so on web the cycle keys are Alt+] / Alt+[.
  /// Native platforms use Alt+Arrow and Ctrl+Tab / Ctrl+Shift+Tab.
  Map<ShortcutActivator, VoidCallback> _cycleBindings(
    bool web,
    VoidCallback next,
    VoidCallback previous,
  ) {
    if (web) {
      return {
        const SingleActivator(LogicalKeyboardKey.bracketRight, alt: true): next,
        const SingleActivator(LogicalKeyboardKey.bracketLeft, alt: true):
            previous,
      };
    }
    return {
      const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): next,
      const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): previous,
      const SingleActivator(LogicalKeyboardKey.tab, control: true): next,
      const SingleActivator(LogicalKeyboardKey.tab, control: true, shift: true):
          previous,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || widget.itemCount == 0) return widget.child;
    final count = widget.itemCount;
    final current = widget.currentIndex;
    final web = widget.isWeb;
    final alt =
        (widget.modifier ?? defaultNavigationShortcutModifier()) ==
        NavigationShortcutModifier.alt;
    return CallbackShortcuts(
      bindings: {
        ..._cycleBindings(web, () => _select((current + 1) % count), () {
          _select((current - 1 + count) % count);
        }),
        for (var i = 0; i < count && i < _digits.length; i++)
          SingleActivator(_digits[i], alt: alt, control: !alt): () =>
              _select(i),
      },
      child: FocusScope(
        node: _scope,
        autofocus: true,
        child: FocusTraversalGroup(
          policy: ReadingOrderTraversalPolicy(),
          child: widget.child,
        ),
      ),
    );
  }
}
