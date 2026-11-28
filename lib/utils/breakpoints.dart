import 'package:flutter/widgets.dart';

/// 全项目统一的响应式断点。
///
/// 约定：所有页面/组件判断宽度时只引用这里，禁止各自写魔数。
/// 判断一律基于「窗口宽度」（[MediaQuery.sizeOf] 的 width），
/// 不看朝向：平板横竖屏、折叠屏展开态、桌面窗口都走同一套规则，
/// 否则同尺寸设备在不同姿态下会出现两套排版。
class Breakpoints {
  const Breakpoints._();

  /// 紧凑区间上界：<600 视为手机（竖屏手机、横屏手机）。
  static const double compactMax = 600.0;

  /// 中等等级上界：600–900 为平板竖屏 / 小窗 / 分屏半宽。
  static const double mediumMax = 900.0;

  /// 展开区间起点：>=900 为平板横屏、桌面大窗。
  static const double expanded = 900.0;

  /// 双栏起点：>=1000 才值得分两栏（否则每栏不足 480dp，卡片过窄）。
  static const double twoPane = 1000.0;

  /// 中等区间单栏最大内容宽度（平板竖屏时居中，避免窄条）。
  static const double mediumContentMax = 780.0;

  /// 展开区间单栏最大内容宽度（760–840 之间取值）。
  static const double expandedContentMax = 840.0;

  /// 详情 / 表单 / 单篇文章类的最大阅读宽度。
  static const double formContentMax = 780.0;

  /// 通用双栏间距。
  static const double gutter = 16.0;

  static double widthOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width;

  static bool isCompact(BuildContext context) =>
      widthOf(context) < compactMax;

  static bool isMedium(BuildContext context) {
    final w = widthOf(context);
    return w >= compactMax && w < mediumMax;
  }

  static bool isExpanded(BuildContext context) => widthOf(context) >= expanded;

  static bool isTwoPane(BuildContext context) =>
      widthOf(context) >= twoPane;

  /// 单栏内容最大宽度：紧凑区间不限（手机本来就窄），
  /// 中等 780、展开 840。
  ///
  /// 注意：>=twoPane 时单栏页仍然是 840，而不是「不限」。
  /// 之前返回 infinity，导致 1200dp 平板上的单栏页（历史/搜索/聊天）
  /// 把正文拉到 1136dp 宽，跟其它页的 840 列对不上，左右留白忽大忽小。
  /// 真正要铺满的双栏页自己显式传 `maxWidth: double.infinity`。
  static double contentMaxOf(BuildContext context) =>
      contentMaxOfWidth(widthOf(context));

  static double contentMaxOfWidth(double width) {
    if (width < compactMax) return double.infinity;
    if (width < mediumMax) return mediumContentMax;
    return expandedContentMax;
  }

  /// 卡片纵向间距：紧凑沿用历史值 10（手机观感不变），宽屏 12。
  static double cardGapOf(BuildContext context) =>
      widthOf(context) < compactMax ? 10.0 : 12.0;

  /// 双栏之间的栏间距：紧凑沿用历史值 10，宽屏 16。
  static double columnGapOf(BuildContext context) =>
      widthOf(context) < compactMax ? 10.0 : 16.0;

  /// 页面级左右留白——**全项目唯一来源**。
  ///
  /// 紧凑（<600）返回调用方传入的历史值（默认 8），保证手机像素级不变；
  /// 中屏 600–900 → 24，宽屏 >=900 → 32。
  /// 任何页面都不允许再写自己的左右边距魔数。
  static double pageInsetOf(BuildContext context, {double compact = 8.0}) {
    final w = widthOf(context);
    if (w < compactMax) return compact;
    if (w < mediumMax) return 24.0;
    return 32.0;
  }

  /// 列表 / 卡片流自身的横向 padding。
  ///
  /// 紧凑区间返回历史值（默认 8，手机零变化）；宽屏返回 0，
  /// 因为宽屏的页边距由 [pageInsetOf] 在页面外壳统一给一次，
  /// 页面内部再给就会变成「32 + 10」双层留白（用户看到的“边距不对”）。
  static double bodyInsetOf(BuildContext context, {double compact = 8.0}) =>
      isCompact(context) ? compact : 0.0;

  /// 详情 / 表单类最大宽度（宽屏也不超过 780，避免长行）。
  static double formMaxOf(BuildContext context) => widthOf(context) < compactMax
      ? double.infinity
      : formContentMax;

  /// 宽屏下的水平留白（紧凑 16，中等 24，展开 32）。
  static double horizontalPaddingOf(BuildContext context) {
    final w = widthOf(context);
    if (w < compactMax) return 16.0;
    if (w < mediumMax) return 24.0;
    return 32.0;
  }
}
