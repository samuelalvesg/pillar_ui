import 'package:material_ui/material_ui.dart';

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
/// The caller decides which [detail] is open (normally from the route) and
/// never checks the width. Below 840 dp one pane shows: the [detail] when
/// given, else the [list]. From 840 dp the [list] keeps [listWidth] and the
/// detail (or [emptyDetail]) takes the rest. At 1600 dp an optional
/// [supporting] pane is added that the user can collapse.
class ListDetailLayout extends StatefulWidget {
  const ListDetailLayout({
    super.key,
    required this.list,
    this.detail,
    this.supporting,
    this.emptyDetail,
    this.listWidth = 360,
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

  // Material minimum touch target.
  static const double _target = 48;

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
        final listW = !panes.showList
            ? 0.0
            : twoPanes
            ? widget.listWidth
            : total;
        final supportW = !panes.showSupportingToggle
            ? 0.0
            : panes.showSupporting
            ? widget.supportingWidth
            : _target;
        final detailW = panes.showDetail
            ? (total - listW - supportW).clamp(0.0, total)
            : 0.0;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Pane(
              width: listW,
              visible: panes.showList,
              label: widget.listLabel,
              child: widget.list,
            ),
            _Pane(
              width: detailW,
              visible: panes.showDetail,
              label: widget.detailLabel,
              child: widget.detail ?? widget.emptyDetail ?? const SizedBox(),
            ),
            _Pane(
              width: supportW,
              visible: panes.showSupportingToggle,
              label: widget.supportingLabel,
              child: _supportingColumn(panes.showSupporting),
            ),
          ],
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
/// but are offstage, without tickers and out of the focus order.
class _Pane extends StatelessWidget {
  const _Pane({
    required this.width,
    required this.visible,
    required this.child,
    this.label,
  });

  final double width;
  final bool visible;
  final Widget child;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Offstage(
        offstage: !visible,
        child: TickerMode(
          enabled: visible,
          child: ExcludeFocus(
            excluding: !visible,
            child: FocusTraversalGroup(
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                label: label,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
