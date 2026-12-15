import 'package:material_ui/material_ui.dart';

import '../themes/app_motion.dart';
import 'navigation_breakpoints.dart';
import 'navigation_chrome.dart';
import 'navigation_item.dart';
import 'navigation_shortcuts.dart';
import 'navigation_style.dart';
import 'scrollable_bottom_nav_bar.dart';

/// Shell de Navegação diretamente integrada ao GoRouter StatefulShellRoute.
/// Usa [navigationShell] como corpo gerenciado pelo roteador.
class ShellNavigationScaffold extends StatelessWidget {
  final Widget navigationShell;
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;
  final List<AdaptiveNavigationItem> items;

  /// Mesmo significado de `AdaptiveNavigationScaffold.navBarHeight`/
  /// `navBarIconPadding`/`navBarLabelGap`/`navRailLabelMaxWidth` - `null`
  /// preserva o comportamento original.
  final double? navBarHeight;
  final double? navBarIconPadding;
  final double? navBarLabelGap;
  final double? navRailLabelMaxWidth;
  final double? navLabelFontSize;
  final double? navRailMinWidth;

  /// Window width (dp) from which the rail replaces the bottom bar.
  final double railBreakpoint;

  /// Window width (dp) from which the rail shows icon and label side by
  /// side. `null` (default) keeps the narrow rail at every width.
  final double? extendedRailBreakpoint;

  /// Alt+] / Alt+[ on web (Alt+Right / Alt+Left or Ctrl+Tab /
  /// Ctrl+Shift+Tab on native) cycle the destinations and
  /// [shortcutModifier]+1..9 jump to one of the first nine.
  final bool enableKeyboardShortcuts;

  /// Modifier of the jump-to-destination shortcuts. `null` (default) picks
  /// Alt, or Control on macOS where Option+digit types symbols.
  final NavigationShortcutModifier? shortcutModifier;

  /// `false` collapses the bottom bar (for example while reading, in sync
  /// with a header that hides). Ignored when the rail is showing.
  final bool bottomBarVisible;

  /// Docked or floating bar and rail; `null` follows [NavigationTheme].
  final NavigationStyle? navStyle;

  /// Gap (dp) between the floating or glass pill and the bottom of the safe
  /// area, so the pill stays above the system gesture inset; `null` follows
  /// [NavigationTheme.floatingBarBottomMargin] (16 by default). Included in
  /// the bottom padding the body gets. The docked bar ignores it.
  final double? floatingBarBottomMargin;

  const ShellNavigationScaffold({
    super.key,
    required this.navigationShell,
    required this.currentIndex,
    required this.onIndexChanged,
    required this.items,
    this.navBarHeight,
    this.navBarIconPadding,
    this.navBarLabelGap,
    this.navRailLabelMaxWidth,
    this.navLabelFontSize,
    this.navRailMinWidth,
    this.railBreakpoint = kDefaultRailBreakpoint,
    this.extendedRailBreakpoint,
    this.enableKeyboardShortcuts = true,
    this.shortcutModifier,
    this.bottomBarVisible = true,
    this.navStyle,
    this.floatingBarBottomMargin,
  });

  @override
  Widget build(BuildContext context) {
    // With no destination there is nothing to navigate: render an empty body.
    if (items.isEmpty) return const Scaffold(body: SizedBox.shrink());
    // An out-of-range index shows an empty body; the chrome stays so the user
    // can still pick a destination.
    final validIndex = currentIndex >= 0 && currentIndex < items.length;
    final dur = AppMotion.duration(context, AppMotion.medium);

    // `navigationShell` (the router's navigator) is mounted once, always:
    // only the chrome around it animates. See [NavBody].
    final navTheme = NavigationTheme.of(context);
    final style = navStyle ?? navTheme.style;
    // Only the floating surface is drawn: the content runs behind the bar,
    // which also gives the glass something to blur.
    final floating = style != NavigationStyle.docked;

    return NavLayout(
      breakpoint: railBreakpoint,
      builder: (context, wide) {
        final showRail = useNavRail(wide, items.length);
        return NavShortcuts(
          enabled: enableKeyboardShortcuts,
          modifier: shortcutModifier,
          currentIndex: currentIndex,
          itemCount: items.length,
          onIndexChanged: onIndexChanged,
          child: Scaffold(
            extendBody: floating,
            body: BottomInsetRestorer(
              active: !floating && (showRail || !bottomBarVisible),
              inset: MediaQuery.paddingOf(context).bottom,
              duration: dur,
              child: NavBody(
                railShadow: style == NavigationStyle.floating,
                showRail: showRail,
                duration: dur,
                rail: NavRail(
                  style: style,
                  items: items,
                  selectedIndex: currentIndex,
                  onSelected: onIndexChanged,
                  extendedBreakpoint: extendedRailBreakpoint,
                  minWidth: navRailMinWidth,
                  labelMaxWidth: navRailLabelMaxWidth,
                  labelFontSize: navLabelFontSize,
                ),
                content: validIndex ? navigationShell : const SizedBox.shrink(),
              ),
            ),
            bottomNavigationBar: BottomBarSlot(
              floating: floating,
              showRail: showRail,
              visible: bottomBarVisible,
              duration: dur,
              bar: ScrollableBottomNavBar(
                blur: navTheme.blur,
                floatingBarBottomMargin: floatingBarBottomMargin,
                style: style,
                items: items,
                currentIndex: currentIndex,
                onIndexChanged: onIndexChanged,
                barHeight: navBarHeight,
                iconPadding: navBarIconPadding,
                labelGap: navBarLabelGap,
                labelFontSize: navLabelFontSize,
              ),
            ),
          ),
        );
      },
    );
  }
}
