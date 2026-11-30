import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// How the navigation chrome sits in the window.
enum NavigationStyle {
  /// Attached to the window edge.
  docked,

  /// A rounded surface with a margin around it.
  floating,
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
  const FloatingNavSurface({super.key, required this.child, this.blur = false});

  final Widget child;
  final bool blur;

  static const radius = BorderRadius.all(Radius.circular(21));

  @override
  Widget build(BuildContext context) {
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
