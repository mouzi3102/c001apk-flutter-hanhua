import 'package:flutter/material.dart';

import '../utils/breakpoints.dart';

/// 宽屏下把内容限宽居中，紧凑区间（<600）完全透传，手机观感零变化。
///
/// 用法（列表页 / 表单页 / 详情页通用）：
/// ```dart
/// Scaffold(body: AdaptiveContent(child: ListView(...)))
/// ```
/// 注意：child 若是可滚动控件，本控件只收窄它的横向宽度，
/// 纵向仍由它在父约束里自行撑满，所以不会出现「浮在中间的空条」。
class AdaptiveContent extends StatelessWidget {
  const AdaptiveContent({
    super.key,
    required this.child,
    this.maxWidth,
    this.useFormWidth = false,
    this.padding,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;

  /// 显式指定最大宽度；为空时按断点自动取单栏宽度。
  final double? maxWidth;

  /// 取详情 / 表单类宽度（780），优先于断点单栏宽度。
  final bool useFormWidth;

  final EdgeInsetsGeometry? padding;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : Breakpoints.widthOf(context);
        final max = maxWidth ??
            (useFormWidth
                ? Breakpoints.formMaxOf(context)
                : Breakpoints.contentMaxOfWidth(available));

        Widget result = child;
        if (max.isFinite && available > max) {
          result = Align(
            alignment: alignment,
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: max),
              child: child,
            ),
          );
        }
        if (padding != null) {
          result = Padding(padding: padding!, child: result);
        }
        return result;
      },
    );
  }
}

/// 宽屏单栏页面的统一外壳——页边距的唯一出口。
///
/// 与 [AdaptiveContent] 的区别：
/// - 紧凑区间（<600）**完全透传**，不额外加任何 padding，手机像素级不变；
/// - 宽屏先按 [Breakpoints.pageInsetOf] 左右各留 24/32（两边恒相等，
///   不会出现「一边 8 一边 32」），再按 [Breakpoints.contentMaxOfWidth]
///   限宽居中。
///
/// 约定：页面内部的可滚动控件**不要再写左右 padding**，宽屏下用
/// `Breakpoints.bodyInsetOf(context, compact: 8)` 取（宽屏返回 0），
/// 否则就是「外壳 32 + 内层 10」的双层留白。
class AdaptivePage extends StatelessWidget {
  const AdaptivePage({
    super.key,
    required this.child,
    this.maxWidth,
    this.useFormWidth = false,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;

  /// 显式最大内容宽度；传 `double.infinity` 表示铺满（双栏页用）。
  final double? maxWidth;

  /// 取详情 / 表单类宽度（780），优先于断点单栏宽度。
  final bool useFormWidth;

  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    if (Breakpoints.isCompact(context)) {
      // 手机：原样返回，页边距仍由页面自己的 padding 负责。
      return child;
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : Breakpoints.widthOf(context);
        final inset = Breakpoints.pageInsetOf(context);
        final inner = (available - inset * 2).clamp(0.0, double.infinity);
        final max = maxWidth ??
            (useFormWidth
                ? Breakpoints.formMaxOf(context)
                : Breakpoints.contentMaxOfWidth(inner));
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          // heightFactor: 1.0 —— 关键。Align 在高约束无限时会把自身撑成无限高，
          // 而 AdaptivePage 会被放在 Column 里（消息页头部卡、聊天输入栏），
          // Column 给非弹性子项的高约束是 infinity，没有这个因子会直接崩布局。
          // 1.0 表示「纵向回卷到子项自身高度」，横向仍铺满可用宽。
          child: Align(
            alignment: alignment,
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: max.isFinite ? max : inner,
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// 列表 + 详情两栏：宽屏时左右并排，窄屏只留 [secondary] 之后由调用方 push。
///
/// 右栏自动限宽（默认 880），避免在 1200dp 平板上把正文拉到 1000dp 以上。
/// 两栏外边距走 [Breakpoints.pageInsetOf]，中间栏间距走
/// [Breakpoints.columnGapOf]（宽屏 16），不再用 1dp 的 VerticalDivider
/// 直接贴住两侧内容——那样左栏右边缘和右栏左边缘的留白会差一条线。
class AdaptiveTwoPane extends StatelessWidget {
  const AdaptiveTwoPane({
    super.key,
    required this.primary,
    required this.secondary,
    this.primaryWidth = 400,
    this.secondaryMaxWidth = 880,
    this.breakpoint = Breakpoints.twoPane,
    this.divider = true,
  });

  final Widget primary;
  final Widget secondary;
  final double primaryWidth;
  final double secondaryMaxWidth;
  final double breakpoint;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final width = Breakpoints.widthOf(context);
    if (width < breakpoint) {
      return secondary;
    }
    // 左右外侧页边距统一（32/24），保证两栏整体居中且左右相等。
    final inset = Breakpoints.pageInsetOf(context);
    final gutter = Breakpoints.columnGapOf(context);
    final inner = (width - inset * 2).clamp(0.0, double.infinity);
    // 左栏宽度随窗口自适应，但不超过窗口的 42%，避免详情被挤得太窄。
    final leftWidth = primaryWidth.clamp(320.0, inner * 0.42);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: inset),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: leftWidth, child: primary),
          if (divider)
            VerticalDivider(width: gutter)
          else
            SizedBox(width: gutter),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: secondaryMaxWidth),
                child: secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 把若干「分组块」（设置分组、表单分区）在宽屏时排成两列。
///
/// 分组高度不一，用两个独立 Column 左右排开比 Wrap 更整齐（不会出现
/// 组内空白）。窄屏时仍单列，顺序不变。
class AdaptiveSectionColumns extends StatelessWidget {
  const AdaptiveSectionColumns({
    super.key,
    required this.children,
    this.twoColumnBreakpoint = Breakpoints.expanded,
    this.gutter = Breakpoints.gutter,
    this.splitAt,
  });

  final List<Widget> children;
  final double twoColumnBreakpoint;
  final double gutter;

  /// 手动指定左侧放几个分组（默认按数量对半）。
  final int? splitAt;

  @override
  Widget build(BuildContext context) {
    final twoColumn = MediaQuery.sizeOf(context).width >= twoColumnBreakpoint;
    if (!twoColumn || children.length < 3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    final split = splitAt ?? (children.length + 1) ~/ 2;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final c in children.take(split)) c],
          ),
        ),
        SizedBox(width: gutter),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final c in children.skip(split)) c],
          ),
        ),
      ],
    );
  }
}

/// 双栏卡片网格：把一个元素列表按「行」两两配对，共享同一条滚动流。
///
/// 只负责排版（Row 内两张卡顶部对齐、各自自然高度），
/// 下拉刷新 / 上拉加载由外层 ListView 的 controller 统一负责，
/// 因此不会出现两列各自滚动导致的分页错乱。
class TwoColumnRow extends StatelessWidget {
  const TwoColumnRow({
    super.key,
    required this.left,
    required this.right,
    this.gutter = 10,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  final Widget left;
  final Widget? right;
  final double gutter;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    if (right == null) {
      return left;
    }
    // 不用 IntrinsicHeight：信息流里混合了横向滚动卡（轮播/宫格），
    // 视口类控件不支持固有尺寸计算，强求等高等同于给宽屏埋雷。
    // 顶部对齐、各自保持自然高度，观感上就是常见的瀑布流两栏。
    return Row(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Expanded(child: left),
        SizedBox(width: gutter),
        Expanded(child: right!),
      ],
    );
  }
}
