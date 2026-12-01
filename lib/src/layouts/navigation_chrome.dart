import 'package:material_ui/material_ui.dart';

import '../themes/app_motion.dart';
import 'navigation_breakpoints.dart';
import 'navigation_item.dart';
import 'navigation_style.dart';

/// The rail both scaffolds share: scrolls when the destinations do not fit,
/// stretches to the full height when they do, and colors the active
/// destination by icon and label only (no indicator pill).
class NavRail extends StatelessWidget {
  const NavRail({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.extendedBreakpoint,
    this.leading,
    this.minWidth,
    this.labelMaxWidth,
    this.labelFontSize,
    this.style = NavigationStyle.docked,
  });

  final List<AdaptiveNavigationItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final double? extendedBreakpoint;
  final Widget? leading;
  final double? minWidth;
  final double? labelMaxWidth;
  final double? labelFontSize;
  final NavigationStyle style;

  /// Without [labelMaxWidth] the label stays on one line and the rail widens
  /// to the longest one; with it the label wraps to two lines instead.
  Widget _label(String label) {
    final style = estiloRotuloDoRail(labelFontSize);
    final maxWidth = labelMaxWidth;
    if (maxWidth == null) return Text(label, style: style);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Text(
        label,
        style: style,
        textAlign: TextAlign.center,
        maxLines: 2,
        softWrap: true,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (style == NavigationStyle.docked) return _rail(context);
    return SafeArea(
      right: false,
      child: Padding(
        // The right side leaves room for the shadow, which the size animation
        // would otherwise clip.
        padding: const EdgeInsets.fromLTRB(
          kFloatingRailMargin,
          kFloatingRailMargin,
          kFloatingNavShadowRoom,
          kFloatingRailMargin,
        ),
        child: FloatingNavSurface(
          glass: style == NavigationStyle.glass,
          borderRadius: kFloatingRailRadius,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: kFloatingRailInset),
            child: _rail(context),
          ),
        ),
      ),
    );
  }

  Widget _rail(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final glass = style == NavigationStyle.glass
        ? GlassNavColors.of(context)
        : null;
    final accent = style == NavigationStyle.docked
        ? null
        : glass?.accent ?? floatingNavAccent(scheme);
    final active = accent ?? navItemColor(scheme, true);
    final inactive =
        glass?.inactive ??
        (accent == null
            ? navItemColor(scheme, false)
            : scheme.onSurfaceVariant);
    final extended = showExtendedNavRail(context, extendedBreakpoint);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: NavigationRail(
              // Same surface as the bottom bar, so both forms of the
              // navigation look alike.
              backgroundColor: style == NavigationStyle.docked
                  ? scheme.surfaceContainer
                  : Colors.transparent,
              // `NavigationRail` asserts on an out-of-range index; `null` is
              // how "no destination selected" is expressed (see
              // [AdaptiveNavigationScaffold.highlightIndex]).
              selectedIndex:
                  (selectedIndex >= 0 && selectedIndex < items.length)
                  ? selectedIndex
                  : null,
              onDestinationSelected: onSelected,
              leading: leading,
              minWidth: minWidth,
              extended: extended,
              labelType: extended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              useIndicator: false,
              selectedIconTheme: IconThemeData(color: active),
              unselectedIconTheme: IconThemeData(color: inactive),
              selectedLabelTextStyle: TextStyle(color: active),
              unselectedLabelTextStyle: TextStyle(color: inactive),
              destinations: [
                for (final item in items)
                  NavigationRailDestination(
                    icon: Tooltip(
                      message: item.label,
                      child: navItemIcon(item),
                    ),
                    selectedIcon: Tooltip(
                      message: item.label,
                      child: accent == null
                          ? navItemIcon(item, selected: true)
                          : GlassNavGlow(
                              color: accent,
                              child: navItemIcon(item, selected: true),
                            ),
                    ),
                    label: item.badgeCount > 0
                        ? Semantics(
                            label: navItemSemanticLabel(item),
                            excludeSemantics: true,
                            child: _label(item.label),
                          )
                        : _label(item.label),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rail + content, told apart by the rail's surface alone. The rail animates
/// in and out as [showRail] flips; [content] stays mounted exactly once (a duplicated
/// subtree would duplicate `Hero` tags and the router's navigator).
class NavBody extends StatelessWidget {
  const NavBody({
    super.key,
    required this.showRail,
    required this.duration,
    required this.rail,
    required this.content,
  });

  final bool showRail;
  final Duration duration;
  final Widget rail;
  final Widget content;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSizeOrCut(
          duration: duration,
          curve: AppMotion.standard,
          child: AnimatedOpacity(
            duration: duration,
            opacity: showRail ? 1 : 0,
            child: showRail ? rail : const SizedBox.shrink(),
          ),
        ),
        Expanded(child: content),
      ],
    );
  }
}

/// Slot of the bottom bar: it collapses when the rail takes over.
class BottomBarSlot extends StatelessWidget {
  const BottomBarSlot({
    super.key,
    required this.showRail,
    required this.visible,
    required this.duration,
    required this.bar,
  });

  final bool showRail;
  final bool visible;
  final Duration duration;
  final Widget bar;

  @override
  Widget build(BuildContext context) {
    return AnimatedSizeOrCut(
      duration: duration,
      curve: AppMotion.standard,
      alignment: Alignment.topCenter,
      child: showRail || !visible ? const SizedBox.shrink() : bar,
    );
  }
}
