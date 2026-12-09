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
    // Flat: its shadow is drawn over the content by [NavBody].
    return FloatingNavSurface(
      glass: style == NavigationStyle.glass,
      borderRadius: BorderRadius.zero,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: kFloatingRailInset),
        child: _rail(context),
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
    this.railShadow = false,
  });

  final bool showRail;
  final Duration duration;
  final Widget rail;
  final Widget content;

  /// Shade the content's leading edge while the rail shows. The shadow lives
  /// inside the content, not beside the rail: the rail's size animation would
  /// clip it, and the content, painted after the rail, would cover it.
  final bool railShadow;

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
        Expanded(
          // Always a Stack, so that [content] keeps its place in the tree
          // when the shadow comes and goes.
          child: Stack(
            fit: StackFit.expand,
            children: [
              content,
              if (railShadow)
                PositionedDirectional(
                  start: 0,
                  top: 0,
                  bottom: 0,
                  width: kFloatingRailShadowWidth,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: AnimatedOpacity(
                        duration: duration,
                        opacity: showRail ? 1 : 0,
                        child: const RailEdgeShadow(),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The soft shade a floating rail casts on the content beside it, fading
/// away from the rail (mirrored in right-to-left).
class RailEdgeShadow extends StatelessWidget {
  const RailEdgeShadow({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final alpha = theme.brightness == Brightness.dark
        ? kFloatingRailShadowOpacityDark
        : kFloatingRailShadowOpacityLight;
    final shadow = theme.colorScheme.shadow;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [
            shadow.withValues(alpha: alpha),
            shadow.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}

/// Gives the body back the bottom system inset while a docked bottom bar is
/// hidden or the rail shows.
///
/// A Scaffold with a `bottomNavigationBar` drops the inset from the body's
/// padding, expecting the bar to cover it; with the docked slot empty nothing
/// does, and content would sit under the gesture area. The padding eases in
/// with the same duration and curve as the slot's collapse, so the bottom of
/// the padded area moves continuously, never in one frame. Always in the
/// tree, so the body keeps its state when [active] flips.
class BottomInsetRestorer extends StatelessWidget {
  const BottomInsetRestorer({
    super.key,
    required this.active,
    required this.inset,
    required this.duration,
    required this.child,
  });

  final bool active;

  /// Bottom system inset, read above the Scaffold.
  final double inset;
  final Duration duration;
  final Widget child;

  Widget _pad(BuildContext context, double t, Widget? child) {
    final data = MediaQuery.of(context);
    return MediaQuery(
      data: data.copyWith(
        padding: data.padding.copyWith(bottom: data.padding.bottom + inset * t),
      ),
      child: child!,
    );
  }

  @override
  Widget build(BuildContext context) {
    final target = active ? 1.0 : 0.0;
    if (duration == Duration.zero) return _pad(context, target, child);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: target),
      duration: duration,
      curve: AppMotion.standard,
      builder: _pad,
      child: child,
    );
  }
}

/// Slot of the bottom bar: it collapses when the rail takes over or the bar
/// hides. The floating slot keeps the bottom system inset as its height, so
/// the body running behind it keeps the inset as padding; the docked one
/// collapses to nothing and [BottomInsetRestorer] hands the inset back.
class BottomBarSlot extends StatelessWidget {
  const BottomBarSlot({
    super.key,
    required this.showRail,
    required this.visible,
    required this.duration,
    required this.bar,
    this.floating = false,
  });

  final bool showRail;
  final bool visible;
  final Duration duration;
  final Widget bar;

  /// The bar floats over the content, so the slot is transparent and only
  /// sets the content's bottom padding: see [_FloatingBarSlot].
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final shown = !showRail && visible;
    if (floating) {
      return _FloatingBarSlot(
        shown: shown,
        duration: duration,
        inset: MediaQuery.paddingOf(context).bottom,
        bar: bar,
      );
    }
    return AnimatedSizeOrCut(
      duration: duration,
      curve: AppMotion.standard,
      alignment: Alignment.topCenter,
      child: shown ? bar : const SizedBox.shrink(),
    );
  }
}

/// Hides in two phases so the content never jumps: first the pill slides
/// down and fades while the slot keeps its height; then the slot, which the
/// scaffold hands to the content as bottom padding, shrinks to the bottom
/// system inset and the bar unmounts. Showing runs the same steps backwards.
/// One controller drives both, so a flip midway reverses from where it is.
class _FloatingBarSlot extends StatefulWidget {
  const _FloatingBarSlot({
    required this.shown,
    required this.duration,
    required this.inset,
    required this.bar,
  });

  final bool shown;

  /// Bottom system inset: the slot never shrinks below it.
  final double inset;

  /// The whole hide or show; each phase takes half.
  final Duration duration;
  final Widget bar;

  @override
  State<_FloatingBarSlot> createState() => _FloatingBarSlotState();
}

class _FloatingBarSlotState extends State<_FloatingBarSlot>
    with SingleTickerProviderStateMixin {
  // 1 is shown, 0 is gone: the slot moves in the lower half, the pill in the
  // upper one.
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: widget.shown ? 1 : 0,
  );
  late final _space = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.5, curve: AppMotion.standard),
  );
  late final _pill = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.5, 1, curve: AppMotion.standard),
  );

  @override
  void didUpdateWidget(covariant _FloatingBarSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    if (oldWidget.shown == widget.shown) return;
    if (widget.duration == Duration.zero) {
      _controller.value = widget.shown ? 1 : 0;
    } else if (widget.shown) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _space.dispose();
    _pill.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: MediaQuery.removePadding(
        context: context,
        removeBottom: true,
        child: widget.bar,
      ),
      builder: (context, bar) {
        final inset = widget.inset;
        if (_controller.value == 0) {
          return SizedBox(width: double.infinity, height: inset);
        }
        final pill = _pill.value;
        final inactive = !widget.shown || pill == 0;
        // The inset is laid out here, outside the part that shrinks, so the
        // slot eases from the full bar down to the inset.
        return Padding(
          padding: EdgeInsets.only(bottom: inset),
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: _space.value,
            child: FractionalTranslation(
              translation: Offset(0, 1 - pill),
              child: Opacity(
                opacity: pill,
                child: IgnorePointer(
                  ignoring: inactive,
                  child: ExcludeSemantics(
                    excluding: inactive,
                    child: ExcludeFocus(excluding: inactive, child: bar!),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
