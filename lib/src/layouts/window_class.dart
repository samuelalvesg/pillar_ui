import 'navigation_breakpoints.dart';

/// Material window width classes.
enum WindowClass { compact, medium, expanded, large, extraLarge }

/// The class for a layout [width] in dp. Each class starts at its lower
/// bound (600, 840, 1200 and 1600 dp).
WindowClass windowClassFor(double width) {
  if (width >= kExtraLargeBreakpoint) return WindowClass.extraLarge;
  if (width >= kLargeBreakpoint) return WindowClass.large;
  if (width >= kExpandedBreakpoint) return WindowClass.expanded;
  if (width >= kDefaultRailBreakpoint) return WindowClass.medium;
  return WindowClass.compact;
}
