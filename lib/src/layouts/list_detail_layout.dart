import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../themes/app_motion.dart';
import 'window_class.dart';

/// Which panes a [ListDetailLayout] shows.
class PaneLayout {
  const PaneLayout({
    required this.showList,
    required this.showDetail,
    required this.showSupporting,
    required this.showSupportingToggle,
  });

  /// The list pane takes space.
  final bool showList;

  /// The detail pane takes space (the selected detail or the empty state).
  final bool showDetail;

  /// The supporting pane is open.
  final bool showSupporting;

  /// The supporting column exists (open, or collapsed to its toggle).
  final bool showSupportingToggle;

  @override
  bool operator ==(Object other) =>
      other is PaneLayout &&
      other.showList == showList &&
      other.showDetail == showDetail &&
      other.showSupporting == showSupporting &&
      other.showSupportingToggle == showSupportingToggle;

  @override
  int get hashCode =>
      Object.hash(showList, showDetail, showSupporting, showSupportingToggle);

  @override
  String toString() =>
      'PaneLayout(list: $showList, detail: $showDetail, '
      'supporting: $showSupporting, toggle: $showSupportingToggle)';
}

/// The one place where window class turns into panes.
///
/// Compact and medium show a single pane: the detail when [hasDetail], else
/// the list. From expanded, list and detail sit side by side. The supporting
/// pane exists only at extra large and only when [hasSupporting].
PaneLayout decidePanes({
  required WindowClass windowClass,
  required bool hasDetail,
  bool hasSupporting = false,
  bool supportingOpen = true,
}) {
  final twoPanes = windowClass.index >= WindowClass.expanded.index;
  final supporting = hasSupporting && windowClass == WindowClass.extraLarge;
  return PaneLayout(
    showList: twoPanes || !hasDetail,
    showDetail: twoPanes || hasDetail,
    showSupporting: supporting && supportingOpen,
    showSupportingToggle: supporting,
  );
}

/// List and detail panes that follow the width the layout really has, so it
/// belongs inside the navigation shell.
///
/// Decisions and their sources (`ui-ux-pillars` SKILL.md section 1 and
/// SPECIFICS.md "Decisions for list-detail"):
/// - The route decides the open detail: the caller passes [detail] (or null)
///   and never checks the width. There is no internal selected item and the
///   first item is never auto-selected; [emptyDetail] should say one clear
///   next step. Back is the caller's route pop and goes to the list at every
///   width.
/// - Below 840 dp (compact and medium) one pane shows: the [detail] when
///   given, else the [list]. Medium is one pane because two panes at medium
///   need a reason (section 1, window class table). The detail slides in from
///   the end edge (and back out on Back) over [AppMotion.medium]; with reduced
///   motion it is a cut. Focus moves to the detail when it opens and returns
///   to the list row that had it when the detail closes.
/// - From 840 dp the [list] keeps [listWidth] and the detail takes the rest,
///   never less than [minDetailWidth]. 360 and 480 dp are project choices, not
///   Material numbers (SKILL.md section 1, pane widths).
/// - At 1600 dp an optional [supporting] pane is added that the user can
///   collapse; the third pane at that width is project decision D5.
/// - One widget tree at every width: hidden panes stay built but offstage,
///   so scroll position and typed text survive a resize (section 1, "keep
///   state across width changes").
/// - Each pane is a labelled focus group. F6 and Shift+F6 move focus between
///   the visible panes; Escape calls [onCloseDetail] on wide windows. Both are
///   keyboard paths for what a splitter would offer (WCAG 2.1.1). There is no
///   draggable splitter: the proportions are fixed per window class, so no
///   pointer alternative is needed (WCAG 2.5.7).
///
/// Selected row: the caller highlights the open item in [list], for example
/// `ListTile(selected: true)` or a `secondaryContainer` background, so the
/// reader never loses the reference (SPECIFICS.md, layout and panes). On
/// compact, going back restores the list scroll and selection because the
/// list stays mounted and offstage.
class ListDetailLayout extends StatefulWidget {
  const ListDetailLayout({
    super.key,
    required this.list,
    this.detail,
    this.supporting,
    this.emptyDetail,
    this.listWidth = 360,
    this.minDetailWidth = 480,
    this.onCloseDetail,
    this.supportingWidth = 320,
    this.listLabel,
    this.detailLabel,
    this.supportingLabel,
    this.supportingInitiallyOpen = true,
    this.collapseSupportingLabel = 'Recolher painel',
    this.expandSupportingLabel = 'Expandir painel',
  });

  final Widget list;

  /// The open detail; null when nothing is selected.
  final Widget? detail;

  /// Third pane, shown from 1600 dp only.
  final Widget? supporting;

  /// Shown in the detail slot on wide windows while [detail] is null.
  final Widget? emptyDetail;

  final double listWidth;

  /// Narrowest the detail may get; the list gives way before it does.
  final double minDetailWidth;

  /// Called on Escape while a [detail] is open on a wide window (expanded and
  /// up). The caller clears the route; on narrow windows Back does it.
  final VoidCallback? onCloseDetail;

  final double supportingWidth;

  /// Screen reader labels of each pane.
  final String? listLabel;
  final String? detailLabel;
  final String? supportingLabel;

  final bool supportingInitiallyOpen;
  final String collapseSupportingLabel;
  final String expandSupportingLabel;

  @override
  State<ListDetailLayout> createState() => _ListDetailLayoutState();
}

class _ListDetailLayoutState extends State<ListDetailLayout> {
  late bool _supportingOpen = widget.supportingInitiallyOpen;

  // Single-pane mode of the last build; focus handoff only applies there.
  bool _single = false;

  // Detail kept alive while it slides out after Back.
  Widget? _lastDetail;

  // List focus owner captured when a detail opens, restored on Back.
  FocusNode? _listFocusBeforeDetail;

  final _listScope = FocusScopeNode(debugLabel: 'list pane');
  final _detailScope = FocusScopeNode(debugLabel: 'detail pane');
  final _supportScope = FocusScopeNode(debugLabel: 'supporting pane');

  // Material minimum touch target.
  static const double _target = 48;

  @override
  void dispose() {
    _listScope.dispose();
    _detailScope.dispose();
    _supportScope.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ListDetailLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    final opened = oldWidget.detail == null && widget.detail != null;
    final closed = oldWidget.detail != null && widget.detail == null;
    if (!_single || (!opened && !closed)) return;
    if (opened) {
      _listFocusBeforeDetail = _listScope.hasFocus
          ? FocusManager.instance.primaryFocus
          : null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusPane(_detailScope);
      });
    } else {
      final previous = _listFocusBeforeDetail;
      _listFocusBeforeDetail = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (previous != null && previous.context != null) {
          previous.requestFocus();
        }
        if (!_listScope.hasFocus) _focusPane(_listScope);
      });
    }
  }

  void _focusPane(FocusScopeNode scope) {
    scope.requestFocus();
    if (scope.focusedChild == null) scope.nextFocus();
  }

  void _cyclePane(List<FocusScopeNode> visible, int step) {
    if (visible.length < 2) return;
    final current = visible.indexWhere((n) => n.hasFocus);
    final next = visible[(current + step + visible.length) % visible.length];
    _focusPane(next);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final window = MediaQuery.sizeOf(context);
        final total = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : window.width;
        final panes = decidePanes(
          windowClass: windowClassFor(total),
          hasDetail: widget.detail != null,
          hasSupporting: widget.supporting != null,
          supportingOpen: _supportingOpen,
        );
        final twoPanes = panes.showList && panes.showDetail;
        _single = !twoPanes;
        if (widget.detail != null) _lastDetail = widget.detail;
        final supportW = !panes.showSupportingToggle
            ? 0.0
            : panes.showSupporting
            ? widget.supportingWidth
            : _target;
        final twoListW = widget.listWidth.clamp(
          0.0,
          (total - supportW - widget.minDetailWidth).clamp(0.0, total),
        );
        final visible = <FocusScopeNode>[
          if (panes.showList) _listScope,
          if (panes.showDetail) _detailScope,
          if (panes.showSupporting) _supportScope,
        ];
        return TweenAnimationBuilder<double>(
          tween: Tween<double>(end: widget.detail != null ? 1 : 0),
          duration: AppMotion.duration(context, AppMotion.medium),
          curve: AppMotion.standard,
          builder: (context, p, _) {
            // `p` is 0 on the list and 1 on the detail; only the single-pane
            // layout reads it, as the slide progress.
            final listW = twoPanes ? twoListW : total * (1 - p);
            final detailW = twoPanes
                ? (total - twoListW - supportW).clamp(0.0, total)
                : total * p;
            final listVisible = twoPanes ? panes.showList : p < 1;
            final detailVisible = twoPanes ? panes.showDetail : p > 0;
            final detail =
                widget.detail ??
                (!twoPanes && p > 0 ? _lastDetail : widget.emptyDetail);
            return CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.f6): () =>
                    _cyclePane(visible, 1),
                const SingleActivator(LogicalKeyboardKey.f6, shift: true): () =>
                    _cyclePane(visible, -1),
                if (twoPanes && widget.detail != null)
                  const SingleActivator(LogicalKeyboardKey.escape): () =>
                      widget.onCloseDetail?.call(),
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Pane(
                    width: listW,
                    contentWidth: twoPanes ? listW : total,
                    contentAlignment: twoPanes
                        ? AlignmentDirectional.centerStart
                        : AlignmentDirectional.centerEnd,
                    visible: listVisible,
                    active: panes.showList,
                    label: widget.listLabel,
                    scope: _listScope,
                    divider: twoPanes,
                    child: widget.list,
                  ),
                  _Pane(
                    width: detailW,
                    contentWidth: twoPanes ? detailW : total,
                    visible: detailVisible,
                    active: panes.showDetail,
                    label: widget.detailLabel,
                    scope: _detailScope,
                    divider: panes.showSupportingToggle,
                    child: detail ?? const SizedBox(),
                  ),
                  _Pane(
                    width: supportW,
                    contentWidth: supportW,
                    visible: panes.showSupportingToggle,
                    active: panes.showSupportingToggle,
                    label: widget.supportingLabel,
                    scope: _supportScope,
                    child: _supportingColumn(panes.showSupporting),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _supportingColumn(bool open) {
    return Column(
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: IconButton(
            constraints: const BoxConstraints(
              minWidth: _target,
              minHeight: _target,
            ),
            tooltip: open
                ? widget.collapseSupportingLabel
                : widget.expandSupportingLabel,
            icon: Icon(open ? Icons.chevron_right : Icons.chevron_left),
            onPressed: () => setState(() => _supportingOpen = !_supportingOpen),
          ),
        ),
        Expanded(
          child: Offstage(
            offstage: !open,
            child: widget.supporting ?? const SizedBox(),
          ),
        ),
      ],
    );
  }
}

/// A pane slot with a fixed width. Hidden panes stay built (state survives)
/// but are offstage, without tickers and out of the focus order. [divider]
/// draws a 1 dp line on the trailing edge, inside [width].
class _Pane extends StatelessWidget {
  const _Pane({
    required this.width,
    required this.contentWidth,
    required this.visible,
    required this.active,
    required this.child,
    required this.scope,
    this.contentAlignment = AlignmentDirectional.centerStart,
    this.divider = false,
    this.label,
  });

  final double width;

  /// Width the child is laid out at; larger than [width] while the pane
  /// slides, so the child keeps its size and is clipped instead of squeezed.
  final double contentWidth;
  final AlignmentGeometry contentAlignment;

  /// Painted (not offstage). During a slide both single-pane slots paint.
  final bool visible;

  /// In the focus and semantics order; false for the pane sliding away.
  final bool active;
  final bool divider;
  final Widget child;
  final FocusScopeNode scope;
  final String? label;

  @override
  Widget build(BuildContext context) {
    // Always wrapped: a conditional wrapper would remount the pane (and lose
    // scroll and typed text) when the divider appears or disappears.
    final content = DecoratedBox(
      decoration: BoxDecoration(
        border: BorderDirectional(
          end: divider
              ? BorderSide(color: Theme.of(context).dividerColor)
              : BorderSide.none,
        ),
      ),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: label,
        child: child,
      ),
    );
    // Always wrapped (see above): the same widgets at every width.
    final sized = ClipRect(
      child: OverflowBox(
        alignment: contentAlignment,
        minWidth: contentWidth,
        maxWidth: contentWidth,
        child: content,
      ),
    );
    return SizedBox(
      width: width,
      child: Offstage(
        offstage: !visible,
        child: TickerMode(
          enabled: visible,
          child: ExcludeSemantics(
            excluding: !active,
            child: ExcludeFocus(
              excluding: !active,
              child: FocusScope(
                node: scope,
                child: FocusTraversalGroup(child: sized),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
