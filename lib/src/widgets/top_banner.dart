import 'dart:async';
import 'dart:collection';

import 'package:material_ui/material_ui.dart';

import '../themes/app_motion.dart';
import '../themes/status_colors.dart';

/// Distance of the banner from the window sides and from the top safe area.
const kTopBannerSideMargin = 20.0;
const kTopBannerTopMargin = 16.0;

/// What the banner is about; picks its colours.
enum TopBannerTone { neutral, success, warning, error }

/// A notice shown at the top: something that arrived, or the result of an
/// action.
class TopBannerMessage {
  const TopBannerMessage({
    required this.title,
    this.body,
    this.icon,
    this.onTap,
    this.duration,
    this.tone = TopBannerTone.neutral,
    this.actionLabel,
    this.onAction,
    this.transient = false,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'actionLabel and onAction go together',
       );

  final TopBannerTone tone;

  /// An optional button, such as "Desfazer"; the banner closes after it.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// The result of the user's own action: it is shown at once and a newer one
  /// replaces it. Other notices wait their turn and are not lost.
  final bool transient;

  final String title;
  final String? body;
  final IconData? icon;

  /// Opens what the notice is about; the banner then closes.
  final VoidCallback? onTap;

  /// Time on screen; longer by default when there is something to open.
  final Duration? duration;

  Duration get effectiveDuration =>
      duration ?? Duration(seconds: onTap == null && onAction == null ? 5 : 8);
}

/// Holds the notices and shows one at a time; the rest wait their turn.
class TopBannerController extends ChangeNotifier {
  final _queue = Queue<TopBannerMessage>();

  TopBannerMessage? get current => _queue.isEmpty ? null : _queue.first;

  void show(TopBannerMessage message) {
    if (message.transient) {
      _queue.removeWhere((m) => m.transient);
      _queue.addFirst(message);
      notifyListeners();
      return;
    }
    _queue.add(message);
    if (_queue.length == 1) notifyListeners();
  }

  /// Closes [message] if it is the one on screen.
  void dismiss(TopBannerMessage message) {
    if (!identical(current, message)) return;
    _queue.removeFirst();
    notifyListeners();
  }
}

/// Draws the current notice over [child], sliding down from the top. Place it
/// once, for example in `MaterialApp.builder`. It never takes focus, is
/// announced to screen readers, and does not time out while one is in use.
class TopBannerHost extends StatefulWidget {
  const TopBannerHost({
    super.key,
    required this.controller,
    required this.closeLabel,
    required this.child,
    this.topOffset = kTopBannerTopMargin,
  });

  final TopBannerController controller;

  /// Gap between the top safe area and the banner. Raise it to keep the
  /// banner below an app bar so it does not cover the back button.
  final double topOffset;

  /// Name of the close button, in the app's language.
  final String closeLabel;
  final Widget child;

  @override
  State<TopBannerHost> createState() => _TopBannerHostState();
}

class _TopBannerHostState extends State<TopBannerHost> {
  Timer? _timer;
  TopBannerMessage? _timed;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restartTimer();
  }

  @override
  void didUpdateWidget(TopBannerHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    oldWidget.controller.removeListener(_onChange);
    widget.controller.addListener(_onChange);
    _restartTimer();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    _timer?.cancel();
    super.dispose();
  }

  void _onChange() {
    _restartTimer();
    setState(() {});
  }

  void _restartTimer() {
    final message = widget.controller.current;
    final keepOpen = MediaQuery.accessibleNavigationOf(context);
    if (identical(message, _timed) && !keepOpen) return;
    _timer?.cancel();
    _timed = message;
    if (message == null || keepOpen) return;
    _timer = Timer(
      message.effectiveDuration,
      () => widget.controller.dismiss(message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.controller.current;
    return Stack(
      children: [
        widget.child,
        Align(
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: AppMotion.duration(context, AppMotion.medium),
            transitionBuilder: (child, animation) => SlideTransition(
              position: Tween(begin: const Offset(0, -1), end: Offset.zero)
                  .chain(CurveTween(curve: AppMotion.emphasized))
                  .animate(animation),
              child: child,
            ),
            child: message == null
                ? const SizedBox.shrink()
                : _Banner(
                    key: ObjectKey(message),
                    message: message,
                    closeLabel: widget.closeLabel,
                    topOffset: widget.topOffset,
                    onClose: () => widget.controller.dismiss(message),
                  ),
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    super.key,
    required this.message,
    required this.closeLabel,
    required this.topOffset,
    required this.onClose,
  });

  final TopBannerMessage message;
  final String closeLabel;
  final double topOffset;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onTap = message.onTap;
    final scheme = theme.colorScheme;
    final status = StatusColors.of(context);
    final (background, foreground) = switch (message.tone) {
      TopBannerTone.neutral => (scheme.surfaceContainerHigh, scheme.onSurface),
      TopBannerTone.success => (status.success, status.onSuccess),
      TopBannerTone.warning => (status.warning, status.onWarning),
      TopBannerTone.error => (scheme.errorContainer, scheme.onErrorContainer),
    };
    final actionLabel = message.actionLabel;
    return SafeArea(
      bottom: false,
      child: Padding(
        // Clear of the edges and of the status bar, so it reads as floating.
        padding: EdgeInsets.fromLTRB(
          kTopBannerSideMargin,
          topOffset,
          kTopBannerSideMargin,
          0,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Semantics(
            container: true,
            liveRegion: true,
            child: GestureDetector(
              // A swipe up closes it.
              onVerticalDragEnd: (details) {
                if ((details.primaryVelocity ?? 0) < 0) onClose();
              },
              child: Material(
                color: background,
                elevation: 6,
                borderRadius: BorderRadius.circular(24),
                clipBehavior: Clip.antiAlias,
                child: Row(
                  children: [
                    Expanded(
                      child: ListTile(
                        textColor: foreground,
                        iconColor: foreground,
                        leading: message.icon == null
                            ? null
                            : Icon(message.icon),
                        title: Text(
                          message.title,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: message.body == null
                            ? null
                            : Text(
                                message.body!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                        onTap: onTap == null
                            ? null
                            : () {
                                onClose();
                                onTap();
                              },
                      ),
                    ),
                    if (actionLabel != null)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: foreground,
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: () {
                          onClose();
                          message.onAction!();
                        },
                        child: Text(actionLabel),
                      ),
                    // No tooltip: the host may sit above the Navigator, where
                    // there is no Overlay.
                    Semantics(
                      label: closeLabel,
                      button: true,
                      child: IconButton(
                        icon: Icon(Icons.close, color: foreground),
                        onPressed: onClose,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
