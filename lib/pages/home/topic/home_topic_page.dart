import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/breakpoints.dart';
import '../../../pages/carousel/carousel_page.dart';
import '../../../pages/home/topic/controller.dart';
import '../../../pages/home/home_page.dart' show TabType;

class HomeTopicPage extends StatefulWidget {
  const HomeTopicPage({super.key, required this.tabType});

  final TabType tabType;

  @override
  State<HomeTopicPage> createState() => _HomeTopicPageState();
}

class _HomeTopicPageState extends State<HomeTopicPage>
    with AutomaticKeepAliveClientMixin {
  late HomeTopicController _homeTopicController;
  late PageController _controller;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _controller =
        PageController(initialPage: widget.tabType == TabType.TOPIC ? 1 : 0);
    _homeTopicController = Get.put(
      HomeTopicController(tabType: widget.tabType),
      tag: widget.tabType.name,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    Get.delete<HomeTopicController>(
      tag: widget.tabType.name,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return _homeTopicController.obx(
      (data) {
        // 主从双栏整体走 AdaptivePage：宽屏左右各 32/24 页边距并按 840 居中，
        // 避免左栏贴边、右栏留白的左右不等；手机（<600）原样透传。
        final nav = ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          itemCount: widget.tabType == TabType.TOPIC
              ? data![0].entities!.length
              : data!.length,
          itemBuilder: (context, index) => IntrinsicHeight(
            child: Obx(
              () => InkWell(
                onTap: () {
                  _homeTopicController.currentIndex.value = index;
                  _controller.jumpToPage(index);
                },
                child: Ink(
                  color: index == _homeTopicController.currentIndex.value
                      ? Theme.of(context).colorScheme.onInverseSurface
                      : Colors.transparent,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: double.infinity,
                        width: 3,
                        color: index == _homeTopicController.currentIndex.value
                            ? Theme.of(context).colorScheme.primary
                            : Colors.transparent,
                      ),
                      Expanded(
                        flex: 1,
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            widget.tabType == TabType.TOPIC
                                ? data[0].entities![index].title.toString()
                                : data[index].title.toString(),
                            style: TextStyle(
                              color: index ==
                                      _homeTopicController.currentIndex.value
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.onSurface,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        final content = Container(
          color: Theme.of(context).colorScheme.onInverseSurface,
          child: PageView.builder(
            controller: _controller,
            scrollDirection: Axis.vertical,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.tabType == TabType.TOPIC
                ? data[0].entities!.length
                : data.length,
            itemBuilder: (context, index) => CarouselPage(
              isInit: false,
              url: widget.tabType == TabType.TOPIC
                  ? data[0].entities![index].url
                  : data[index].url,
              title: widget.tabType == TabType.TOPIC
                  ? data[0].entities![index].title
                  : data[index].title,
              isHomeCard: true,
            ),
          ),
        );

        if (Breakpoints.isCompact(context)) {
          // 手机：保持原来的 22/78 比例，像素级不变。
          return Row(
            children: [
              Expanded(flex: 22, child: nav),
              Expanded(flex: 78, child: content),
            ],
          );
        }

        // 平板 / 宽屏：分类栏 128dp，页边距 16dp。
        // 128 的依据：最长词「穿戴设备」5 字 ×15sp ≈ 75dp，两侧各留约 26dp，
        // 再窄就会贴边甚至省略号；真要继续收只能缩字号，不建议。
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Container(
                width: 128,
                decoration: BoxDecoration(
                  border: Border(
                    right: BorderSide(
                      color: Theme.of(context)
                          .colorScheme
                          .outlineVariant
                          .withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                ),
                child: nav,
              ),
              const SizedBox(width: Breakpoints.gutter),
              Expanded(child: content),
            ],
          ),
        );
      },
      onEmpty: _buildPlaceholder(
        onTap: _homeTopicController.onReload,
        child: const Text('暂无数据'),
      ),
      onError: (error) => _buildPlaceholder(
        onTap: _homeTopicController.onReload,
        child: Text(error ?? '未知错误'),
      ),
    );
  }

  /// 空态 / 错误态占位：在可用高度内垂直居中，左右留白取同一个页面 token。
  /// 旧实现是 `Container(alignment: center, padding: all(10))`，宽屏上内容
  /// 只占顶部一小条、下方留下大片空白；手机（<600）分支数值与改前一致。
  Widget _buildPlaceholder({
    required Function() onTap,
    required Widget child,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: Breakpoints.pageInsetOf(context, compact: 10),
                  vertical: 10,
                ),
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }
}
