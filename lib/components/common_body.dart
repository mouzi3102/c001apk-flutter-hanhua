import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'app_loading_indicator.dart';
import 'package:get/get.dart';

import '../components/footer.dart';
import '../components/small_refresh_indicator.dart';
import '../components/item_card.dart';
import '../logic/model/feed/datum.dart';
import '../utils/breakpoints.dart';
import '../logic/state/loading_state.dart';
import '../pages/common/common_controller.dart';

/// 空态 / 错误态占位：自身可滚动，所以列表页即使加载失败也能下拉刷新
Widget _bodyState(
  String text,
  Function() onTap, {
  IconData? icon,
  String? hint,
}) {
  return LayoutBuilder(
    builder: (context, constraints) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 32.0,
                vertical: 24.0,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      size: 56,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15),
                  ),
                  if (hint != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      hint,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: onTap,
                    child: const Text('点击重试'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

Widget commonBody(
  CommonController commonController, {
  bool isHomeCard = false,
  bool isReply2Reply = false,
  bool twoColumn = false,
  dynamic uid,
}) {
  return Obx(
    () => SmallRefreshIndicator(
      indicatorKey: commonController.refreshKey,
      onRefresh: () async {
        commonController.onReset();
        await commonController.onGetData();
        // 刷新完成后恢复胶囊导航为展开态
        commonController.returnTopController?.setNavExpanded(true);
      },
      child: buildBody(
        commonController,
        isHomeCard: isHomeCard,
        isReply2Reply: isReply2Reply,
        twoColumn: twoColumn,
        uid: uid,
      ),
    ),
  );
}

Widget buildBody(
  CommonController commonController, {
  bool isHomeCard = false,
  bool isReply2Reply = false,
  bool twoColumn = false,
  dynamic uid,
  Function(
    dynamic id,
    dynamic uname,
    dynamic fid,
  )? onReply,
}) {
  switch (commonController.loadingState.value) {
    case Empty():
      return _bodyState(
        '暂无数据',
        () {
          commonController.isEnd = false;
          commonController.setLoadingState(LoadingState.loading());
          commonController.onGetData(true);
        },
        icon: Icons.inbox_outlined,
        hint: '下拉可刷新',
      );
    case Error():
      return _bodyState(
        (commonController.loadingState.value as Error).errMsg,
        () {
          commonController.isEnd = false;
          commonController.setLoadingState(LoadingState.loading());
          commonController.onGetData(true);
        },
        icon: Icons.wifi_off_rounded,
        hint: '下拉可重新加载',
      );
    case Success():
      var dataList = (commonController.loadingState.value as Success).response
          as List<Datum>;

      var bottomPadding = MediaQuery.of(Get.context!).padding.bottom;
      // 宽屏双栏：>=1000dp 时每行放两张卡，仍共用同一个 ScrollController，
      // 下拉刷新与上拉加载走原来的分页逻辑，不会因为分栏而错乱。
      final useTwoColumn = twoColumn &&
          !isReply2Reply &&
          MediaQuery.sizeOf(Get.context!).width >= Breakpoints.twoPane;
      if (useTwoColumn) {
        // 瀑布流双栏：每张卡片按自身高度落到当前较矮的一列。
        // 之前是「两两配对成一行」，行高取两张卡的最大值，
        // 一侧遇到长图文时另一侧就留出一大片空白（首页最明显）。
        final int itemCount = dataList.length;
        // 双栏页不套 AdaptivePage（否则 840 限宽会把两栏挤成 406），
        // 页边距在这里给一次：左右相等、取同一个 token（24/32）。
        return LayoutBuilder(
          builder: (ctx, constraints) {
            final inset = Breakpoints.pageInsetOf(ctx);
            return CustomScrollView(
              controller: commonController.scrollController,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.only(
                    left: inset,
                    top: 8,
                    right: inset,
                  ),
                  sliver: SliverMasonryGrid.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: Breakpoints.cardGapOf(ctx),
                    crossAxisSpacing: Breakpoints.columnGapOf(ctx),
                    childCount: itemCount,
                    itemBuilder: (_, index) {
                      // 提前四张触发预加载，滑到底之前就把下一页接进来。
                      if (index >= itemCount - 4 &&
                          !commonController.isEnd &&
                          !commonController.isLoading) {
                        commonController.setFooterState(LoadingState.loading());
                        commonController.onGetData(false);
                      }
                      return itemCard(
                        dataList[index],
                        isHomeCard: isHomeCard,
                        isReply2Reply: false,
                        isTopReply: false,
                        uid: uid,
                        onBlock: commonController.onBlock,
                        onReply: onReply,
                        onDelete: commonController.postLikeDeleteFollow,
                        onLike: commonController.onLike,
                        onPM: commonController.onPM,
                      );
                    },
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.only(bottom: 8 + bottomPadding),
                  sliver: SliverToBoxAdapter(
                    child: footerWidget(commonController.footerState.value, () {
                      commonController.isEnd = false;
                      commonController.setFooterState(LoadingState.loading());
                      commonController.onGetData(false);
                    }),
                  ),
                ),
              ],
            );
          },
        );
      }
      // 单栏：页边距与限宽在这里一次算清，只产出一个左右的 padding。
      // 手机（<600）恒为 8，与改动前像素级一致；宽屏左右恒相等，
      // 内容不超过 contentMax（840），不再出现「左 8 右 32」或
      // 「外壳 32 + 内层 10」的双层留白。
      return LayoutBuilder(
        builder: (ctx, constraints) {
          final available = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : Breakpoints.widthOf(ctx);
          final compact = Breakpoints.isCompact(ctx);
          final maxContent = Breakpoints.contentMaxOfWidth(available);
          final usable = (available - Breakpoints.pageInsetOf(ctx) * 2)
              .clamp(0.0, double.infinity);
          final contentWidth = usable < maxContent ? usable : maxContent;
          final hPad = compact
              ? Breakpoints.pageInsetOf(ctx, compact: 8)
              : (available - contentWidth) / 2;
          return ListView.separated(
            controller: commonController.scrollController,
            physics: AlwaysScrollableScrollPhysics(
              parent: isReply2Reply
                  ? const ClampingScrollPhysics()
                  : const BouncingScrollPhysics(),
            ),
            // 回复流（isReply2Reply）不是页面级列表，它挂在详情页右栏或
            // 帖子详情里，页边距由父容器给；这里必须保持原样只留底部安全区，
            // 否则手机端会凭空多出 8dp 横向缩进，观感与 16.8.8 不一致。
            padding: isReply2Reply
                ? EdgeInsets.only(bottom: bottomPadding)
                : EdgeInsets.only(
                    left: hPad,
                    top: 8,
                    right: hPad,
                    bottom: 8 + bottomPadding,
                  ),
            itemCount: dataList.length + 1,
            itemBuilder: (_, index) {
              if (index == dataList.length) {
                if (!commonController.isEnd && !commonController.isLoading) {
                  commonController.setFooterState(LoadingState.loading());
                  commonController.onGetData(false);
                }
                return Obx(
                    () => footerWidget(commonController.footerState.value, () {
                          commonController.isEnd = false;
                          commonController.setFooterState(LoadingState.loading());
                          commonController.onGetData(false);
                        }));
              } else {
                return itemCard(
                  dataList[index],
                  isHomeCard: isHomeCard,
                  isReply2Reply: isReply2Reply,
                  isTopReply: isReply2Reply && index == 0,
                  uid: uid,
                  onBlock: commonController.onBlock,
                  onReply: onReply,
                  onDelete: commonController.postLikeDeleteFollow,
                  onLike: commonController.onLike,
                  onPM: commonController.onPM,
                );
              }
            },
            separatorBuilder: (_, index) => isReply2Reply
                ? const Divider(height: 1)
                : SizedBox(height: Breakpoints.cardGapOf(ctx)),
          );
        },
      );
  }
  return Container(
    height: 80,
    alignment: Alignment.center,
    padding: const EdgeInsets.all(10.0),
    child: const AppLoadingIndicator(),
  );
}
