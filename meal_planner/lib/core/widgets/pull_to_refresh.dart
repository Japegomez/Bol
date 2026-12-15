import 'dart:math';

import 'package:flutter/material.dart';

enum _Phase { idle, pulling, refreshing, closing }

/// Pull-to-refresh whose spinner has its own space above [child].
///
/// [RefreshIndicator] paints its spinner on top of the list. Here the list is
/// moved down instead, and stays there until [onRefresh] completes.
class PullToRefresh extends StatefulWidget {
  const PullToRefresh({
    required this.onRefresh,
    required this.child,
    super.key,
  });

  /// Space kept above the list while refreshing.
  static const double gapHeight = 64;

  final RefreshCallback onRefresh;
  final Widget child;

  @override
  State<PullToRefresh> createState() => _PullToRefreshState();
}

class _PullToRefreshState extends State<PullToRefresh>
    with SingleTickerProviderStateMixin {
  static const _spinnerSize = 28.0;
  static const _gapDuration = Duration(milliseconds: 200);

  /// Share of the viewport to pull before [RefreshIndicator] arms itself.
  static const _armedViewportFraction = 0.25 / 1.5;

  /// Open fraction of the reserved gap.
  late final AnimationController _gap;

  /// Space the list leaves above itself when it bounces (iOS).
  final _bounce = ValueNotifier<double>(0);

  _Phase _phase = _Phase.idle;
  bool _spinning = false;
  double _pulled = 0;
  double _pulledWithoutBounce = 0;
  double _pullProgress = 0;

  @override
  void initState() {
    super.initState();
    _gap = AnimationController(vsync: this, duration: _gapDuration);
    _gap.addListener(_settleWhenClosed);
    _bounce.addListener(_settleWhenClosed);
  }

  @override
  void dispose() {
    _gap.dispose();
    _bounce.dispose();
    super.dispose();
  }

  void _settleWhenClosed() {
    if (_phase == _Phase.closing && _gap.value == 0 && _bounce.value == 0) {
      _phase = _Phase.idle;
    }
  }

  void _onStatusChange(RefreshIndicatorStatus? status) {
    switch (status) {
      case RefreshIndicatorStatus.drag:
        _phase = _Phase.pulling;
        _spinning = false;
        _pulled = 0;
        _pulledWithoutBounce = 0;
        _pullProgress = 0;
      case RefreshIndicatorStatus.snap:
        setState(() {
          _phase = _Phase.refreshing;
          _spinning = true;
        });
        _gap.animateTo(1, curve: Curves.easeOut);
      case RefreshIndicatorStatus.done:
      case RefreshIndicatorStatus.canceled:
        _phase = _Phase.closing;
        _gap.animateTo(0, curve: Curves.easeOut);
        _settleWhenClosed();
      case RefreshIndicatorStatus.armed:
      case RefreshIndicatorStatus.refresh:
      case null:
        break;
    }
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    final metrics = notification.metrics;

    if (_phase == _Phase.pulling) {
      // Android reports the pull as overscroll and keeps the list still, so the
      // gap follows the finger. On iOS the list itself moves down.
      if (notification is OverscrollNotification) {
        _pulled -= notification.overscroll;
        _pulledWithoutBounce -= notification.overscroll;
      } else if (notification is ScrollUpdateNotification) {
        final delta = notification.scrollDelta ?? 0;
        _pulled -= delta;
        if (_pulledWithoutBounce > 0) _pulledWithoutBounce -= delta;
      }
      final armedAt = metrics.viewportDimension * _armedViewportFraction;
      if (armedAt > 0) {
        _pullProgress = (_pulled / armedAt).clamp(0, 1);
        _gap.value = (_pulledWithoutBounce / armedAt).clamp(0, 1);
      }
    }

    _bounce.value = max(0, metrics.minScrollExtent - metrics.pixels);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: AnimatedBuilder(
        animation: Listenable.merge([_gap, _bounce]),
        builder: (context, child) {
          final gap = _gap.value * PullToRefresh.gapHeight;
          final space = gap + _bounce.value;
          return Stack(
            fit: StackFit.passthrough,
            children: [
              Padding(
                padding: EdgeInsets.only(top: gap),
                child: child,
              ),
              if (_phase != _Phase.idle && space > 0)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: space,
                  child: IgnorePointer(
                    child: Center(
                      child: SizedBox.square(
                        dimension:
                            _spinnerSize *
                            min(1, space / PullToRefresh.gapHeight),
                        child: CircularProgressIndicator(
                          value: _spinning ? null : _pullProgress * 0.75,
                          strokeWidth: 3,
                          semanticsLabel: MaterialLocalizations.of(
                            context,
                          ).refreshIndicatorSemanticLabel,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
        child: RefreshIndicator.noSpinner(
          onRefresh: widget.onRefresh,
          onStatusChange: _onStatusChange,
          child: widget.child,
        ),
      ),
    );
  }
}
