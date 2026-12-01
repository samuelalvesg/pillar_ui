import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// How the navigation chrome sits in the window.
enum NavigationStyle {
  /// Attached to the window edge.
  docked,

  /// A solid rounded surface with a margin around it, in the colours of the
  /// theme. The bar is a low pill. This is the default.
  floating,

  /// The same shape as a glass, with the content blurred behind the bar.
  /// Optional: the blur costs a pass on every frame and is not yet measured.
  glass,
}

/// Opacity of the dark glass: the labels keep 4.5:1 over any content.
const kGlassNavOpacity = 0.72;

/// Colour of the selected destination on the solid floating surface: the app's
/// brand colour in the tone that reads on it.
Color floatingNavAccent(ColorScheme scheme) =>
    scheme.brightness == Brightness.light
    ? scheme.onPrimaryContainer
    : scheme.primary;

/// The floating bar is a low pill: its height, margins and inner side padding.
const kPillNavBarHeight = 56.0;
const kPillNavBarSideMargin = 20.0;
const kPillNavBarBottomMargin = 16.0;
const kPillNavBarInset = 8.0;

/// Colour of an inactive destination on the dark glass.
const kGlassNavInactive = Color(0xB3FFFFFF);

/// Which glass [NavigationStyle.glass] draws.
enum GlassNavTone {
  /// Dark glass in both themes.
  dark,

  /// Light glass in the light theme, dark glass in the dark one.
  adaptive,
}

/// Opacity of the light glass: higher than the dark one, so that the brand
/// colour keeps 4.5:1 over dark content.
const kLightGlassNavOpacity = 0.88;

/// Share of `outlineVariant` kept for the dark glass border, so the line sits
/// close to the glass surface.
const kDarkGlassBorderOpacity = 0.2;

/// Share of `outlineVariant` kept for the solid pill's border in the dark
/// theme, which is too strong at full strength.
const kSolidDarkNavBorderOpacity = 0.5;

/// The colours of the glass for the current theme.
class GlassNavColors {
  const GlassNavColors._({
    required this.surface,
    required this.inactive,
    required this.accent,
    required this.border,
    required this.scheme,
  });

  factory GlassNavColors.of(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light =
        NavigationTheme.of(context).glassTone == GlassNavTone.adaptive &&
        scheme.brightness == Brightness.light;
    if (light) {
      return GlassNavColors._(
        surface: Colors.white.withValues(alpha: kLightGlassNavOpacity),
        inactive: const Color(0xB3000000),
        accent: scheme.onPrimaryContainer,
        border: Colors.black.withValues(alpha: 0.08),
        scheme: scheme.copyWith(
          surfaceContainer: Colors.white,
          onSurface: Colors.black,
        ),
      );
    }
    final darkScheme = ColorScheme.fromSeed(
      seedColor: scheme.primary,
      brightness: Brightness.dark,
    ).copyWith(surfaceContainer: Colors.black, onSurface: Colors.white);
    return GlassNavColors._(
      surface: Colors.black.withValues(alpha: kGlassNavOpacity),
      inactive: kGlassNavInactive,
      accent: glassNavAccent(scheme),
      border: darkScheme.outlineVariant.withValues(
        alpha: kDarkGlassBorderOpacity,
      ),
      scheme: darkScheme,
    );
  }

  /// The translucent surface over the blur.
  final Color surface;
  final Color inactive;
  final Color accent;
  final Color border;

  /// Used inside the glass, so that focus and hover stay visible.
  final ColorScheme scheme;
}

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
    this.glassTone = GlassNavTone.dark,
  });

  final NavigationStyle style;

  /// Only applies to [NavigationStyle.glass].
  final GlassNavTone glassTone;

  /// Frosted floating bar, with the content passing behind it. Costs a blur
  /// pass on every frame, so measure on the target devices before enabling.
  final bool blur;

  static NavigationTheme of(BuildContext context) =>
      Theme.of(context).extension<NavigationTheme>() ?? const NavigationTheme();

  @override
  NavigationTheme copyWith({
    NavigationStyle? style,
    bool? blur,
    GlassNavTone? glassTone,
  }) => NavigationTheme(
    style: style ?? this.style,
    blur: blur ?? this.blur,
    glassTone: glassTone ?? this.glassTone,
  );

  @override
  NavigationTheme lerp(ThemeExtension<NavigationTheme>? other, double t) =>
      other is NavigationTheme && t >= 0.5 ? other : this;
}

/// Margin around a floating bar or rail.
const kFloatingNavMargin = 12.0;

/// Space beside a floating rail for its shadow.
const kFloatingNavShadowRoom = 8.0;

/// The floating rail sits close to the window edges, with softer corners than
/// the pill bar.
const kFloatingRailMargin = 6.0;
const kFloatingRailRadius = BorderRadius.all(Radius.circular(16));

/// Space inside the floating rail, above and below the items, for the glow of
/// the selected one.
const kFloatingRailInset = 8.0;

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

  /// Corners of the surface: [radius] for the rail, round ends for the bar.
  final BorderRadius borderRadius;

  static const radius = BorderRadius.all(Radius.circular(21));

  Widget _glass(BuildContext context) {
    final colors = GlassNavColors.of(context);
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: BorderSide(color: colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Theme(
            data: Theme.of(context).copyWith(colorScheme: colors.scheme),
            child: child,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (glass) return _glass(context);
    final scheme = Theme.of(context).colorScheme;
    final color = scheme.surfaceContainer;
    final surface = Material(
      color: blur ? color.withValues(alpha: kBlurredNavOpacity) : color,
      elevation: blur ? 0 : 3,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: BorderSide(
          color: scheme.brightness == Brightness.dark
              ? scheme.outlineVariant.withValues(
                  alpha: kSolidDarkNavBorderOpacity,
                )
              : scheme.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
    if (!blur) return surface;
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: surface,
      ),
    );
  }
}
