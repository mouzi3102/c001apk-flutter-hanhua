import 'dart:math';

import 'package:flutter/material.dart';

import '../../../utils/emoji_util.dart';

/// 表情选择面板（回帖页 / 发帖回复弹窗 / 私信页三处共用）。
///
/// 尺寸规则在此统一收口，宿主只负责把候选高度（键盘高 / 默认高）传进来：
///
/// * 高度上限按屏高比例：宽 >= 高（横屏）≤ 40%，竖屏 ≤ 45%；
/// * 列数随窗口宽度自适应，窄屏保持原有 7 列，宽屏按目标格子宽度均分；
/// * 内部为可滚动的 [GridView]，高度受限时纵向滚动，不挤占整屏。
class EmotePanel extends StatelessWidget {
  const EmotePanel({
    super.key,
    required this.index,
    required this.onClick,
  });

  final int index;
  final Function(String emoji) onClick;

  /// 面板高度占屏高的比例上限。
  static double _heightRatioOf(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.width >= size.height ? 0.40 : 0.45;
  }

  /// 面板允许的最大高度（按屏高比例换算，不写死像素）。
  static double maxPanelHeightOf(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.height * _heightRatioOf(context);
  }

  /// 宿主传入候选高度后，再用屏高上限收口：
  /// 先在 [fallback] 与键盘高之间取较大值，最后与屏高上限取较小值。
  static double resolveHeight(
    BuildContext context, {
    required double keyboardHeight,
    required double fallback,
  }) {
    double height = fallback;
    if (keyboardHeight != 0) height = max(height, keyboardHeight);
    return min(height, maxPanelHeightOf(context));
  }

  /// 按窗口宽度计算列数：目标格子约 44dp，窄屏保底 7 列，宽屏最多 16 列。
  static int _crossAxisCountOf(double width) {
    const sidePadding = 10.0;
    const spacing = 10.0;
    const cellTarget = 44.0;
    final available = width - sidePadding * 2;
    var count = ((available + spacing) / (cellTarget + spacing)).floor();
    return count.clamp(7, 16);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final crossAxisCount = _crossAxisCountOf(size.width);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxPanelHeightOf(context)),
      child: GridView.count(
        padding: const EdgeInsets.only(left: 10, right: 10),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        crossAxisCount: crossAxisCount,
        childAspectRatio: 1.0,
        children: (EmojiUtil.emojiMap.keys.toList()..removeRange(0, 4))
            .map(
              (emoji) => Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onClick(emoji),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Image.asset(
                        'assets/emojis/${EmojiUtil.emojiMap[emoji]}'),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
