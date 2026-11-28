import 'package:flutter/material.dart';

import 'app_loading_indicator.dart';

/// 下拉刷新：手势与触发逻辑仍由系统 [RefreshIndicator.noSpinner] 负责，
/// 指示器换成全站统一的 [AppLoadingIndicator]（纯圆弧、无白底无阴影），
/// 与页面加载时的圆环保持一致，只是尺寸更小。
///
/// 指示器出现时会把列表整体下移一个窄条的高度（[AnimatedPadding]），
/// 让圆环独占顶部空档，避免直接压在文字/卡片上。
class SmallRefreshIndicator extends StatefulWidget {
  const SmallRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
    this.indicatorKey,
    this.notificationPredicate,
    this.size = 22,
    this.topPadding = 6.0,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  /// 外部可用 `RefreshIndicatorState.show()` 主动触发刷新
  final GlobalKey<RefreshIndicatorState>? indicatorKey;

  /// 透传给底层 RefreshIndicator 的滚动通知过滤（如只在顶层列表生效）
  final ScrollNotificationPredicate? notificationPredicate;

  /// 指示器直径
  final double size;
  final double topPadding;

  @override
  State<SmallRefreshIndicator> createState() => _SmallRefreshIndicatorState();
}

class _SmallRefreshIndicatorState extends State<SmallRefreshIndicator> {
  RefreshIndicatorStatus? _status;
  // 重入保护：主动 show() 与手势触发可能叠在一起，
  // 之前没有任何互斥，一次下拉能连着打接口好几轮。
  bool _running = false;

  /// 只在「越过阈值之后」显示。
  ///
  /// drag 状态在列表停在顶部、手指刚开始滚的那一刻就建立，
  /// 把它算进来会导致从顶部往上滑（内容向前走）也点亮圆环，
  /// 看起来就像刷新动画。真正的下拉要 armed 之后才算数。
  bool get _visible {
    switch (_status) {
      case RefreshIndicatorStatus.armed:
      case RefreshIndicatorStatus.snap:
      case RefreshIndicatorStatus.refresh:
        return true;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // 指示器所在窄条的高度：圆环 + 上下留白
    final double band = widget.size + widget.topPadding * 2;
    return Stack(
      children: [
        RefreshIndicator.noSpinner(
          key: widget.indicatorKey,
          onRefresh: () async {
            if (_running) return;
            _running = true;
            try {
              await widget.onRefresh();
            } finally {
              _running = false;
            }
          },
          notificationPredicate: widget.notificationPredicate ??
              defaultScrollNotificationPredicate,
          onStatusChange: (status) {
            if (!mounted) return;
            if (_status != status) {
              setState(() => _status = status);
            }
          },
          // 刷新期间把列表往下让出一个空档，圆环就不会浮在内容上面
          child: AnimatedPadding(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            // 只在 refresh 阶段让出空档。旧实现在 drag/armed 就把 padding
            // 插进滚动视图，内容被顶下去又触发一次 overscroll 通知，
            // 手指按着不放时 RefreshIndicator 会在 armed→refresh 之间反复循环。
            padding: EdgeInsets.only(
              top: _status == RefreshIndicatorStatus.refresh ? band : 0,
            ),
            child: widget.child,
          ),
        ),
        if (_visible)
          Positioned(
            top: widget.topPadding,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: AppLoadingIndicator(size: widget.size),
              ),
            ),
          ),
      ],
    );
  }
}
