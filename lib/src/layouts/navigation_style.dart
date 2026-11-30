import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// How the navigation chrome sits in the window.
enum NavigationStyle {
  /// Attached to the window edge.
  docked,

  /// A rounded surface with a margin around it.
  floating,

  /// A floating dark glass, with the content blurred behind the bar. For
  /// testing: the blur costs a pass on every frame and is not yet measured.
  glass,
}

/// Opacity of the dark glass: the labels keep 4.5:1 over any content.
const kGlassNavOpacity = 0.72;

/// The glass bar is a low pill: its height, margins and inner side padding.
const kGlassNavBarHeight = 56.0;
const kGlassNavBarSideMargin = 20.0;
const kGlassNavBarBottomMargin = 16.0;
const kGlassNavBarInset = 8.0;

/// Colour of an inactive destination on the dark glass.
const kGlassNavInactive = Color(0xB3FFFFFF);

/// Colour of the selected destination on the dark glass: the app's brand
/// colour in its tone for dark surfaces.
Color glassNavAccent(ColorScheme scheme) => ColorScheme.fromSeed(
  seedColor: scheme.primary,
  brightness: Brightness.dark,
).primary;

/// Soft light behind the selected icon on the dark glass.
class GlassNavGlow extends StatelessWidget {
  const GlassNavGlow({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: 0.25),
          blurRadius: 18,
          spreadRadius: 2,
        ),
      ],
    ),
    child: child,
  );
}

/// The one place an app picks the look of its navigation: register it in the
/// themes and every scaffold follows. A scaffold's `navStyle` overrides it.
///
/// ```dart
/// AppTheme.light(extensions: const [
///   NavigationTheme(style: NavigationStyle.docked),
/// ]);
/// ```
@immutable
class NavigationTheme extends ThemeExtension<NavigationTheme> {
  const NavigationTheme({
    this.style = NavigationStyle.floating,
    this.blur = false,
  });

  final NavigationStyle style;

  /// Frosted floating bar, with the content passing behind it. Costs a blur
  /// pass on every frame, so measure on the target devices before enabling.
  final bool blur;

  static NavigationTheme of(BuildContext context) =>
      Theme.of(context).extension<NavigationTheme>() ?? const NavigationTheme();

  @override
  NavigationTheme copyWith({NavigationStyle? style, bool? blur}) =>
      NavigationTheme(style: style ?? this.style, blur: blur ?? this.blur);

  @override
  NavigationTheme lerp(ThemeExtension<NavigationTheme>? other, double t) =>
      other is NavigationTheme && t >= 0.5 ? other : this;
}

/// Margin around a floating bar or rail.
const kFloatingNavMargin = 12.0;

/// Opacity of the blurred surface: high enough for the inactive labels to keep
/// 4.5:1 whatever passes behind.
const kBlurredNavOpacity = 0.92;

/// The rounded surface shared by the floating bar and rail.
class FloatingNavSurface extends StatelessWidget {
  const FloatingNavSurface({
    super.key,
    required this.child,
    this.blur = false,
    this.glass = false,
    this.borderRadius = radius,
  });

  final Widget child;
  final bool blur;
  final bool glass;

  /// Corners of the glass; the solid surface always uses [radius].
  final BorderRadius borderRadius;

  static const radius = BorderRadius.all(Radius.circular(21));

  /// Dark colours inside the glass, so that focus and hover stay visible.
  Widget _glass(BuildContext context) {
    final theme = Theme.of(context);
    final dark = ColorScheme.fromSeed(
      seedColor: theme.colorScheme.primary,
      brightness: Brightness.dark,
    ).copyWith(surfaceContainer: Colors.black, onSurface: Colors.white);
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Material(
          color: Colors.black.withValues(alpha: kGlassNavOpacity),
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Theme(
            data: theme.copyWith(colorScheme: dark),
            child: child,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (glass) return _glass(context);
    final color = Theme.of(context).colorScheme.surfaceContainer;
    final surface = Material(
      color: blur ? color.withValues(alpha: kBlurredNavOpacity) : color,
      elevation: blur ? 0 : 3,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: child,
    );
    if (!blur) return surface;
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: surface,
      ),
    );
  }
}
