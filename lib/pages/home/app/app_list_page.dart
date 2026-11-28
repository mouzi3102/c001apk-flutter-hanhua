import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';

import '../../../components/adaptive_layout.dart';
import '../../../components/frosted_fab.dart';
import '../../../components/small_refresh_indicator.dart';
import '../../../pages/home/app/app_list_controller.dart';
import '../../../pages/home/return_top_controller.dart';
import '../../../utils/app_theme.dart';
import '../../../utils/breakpoints.dart';
import '../../../utils/extensions.dart';
import '../../../utils/storage_util.dart';

class AppListPage extends StatefulWidget {
  const AppListPage({super.key});

  @override
  State<AppListPage> createState() => _AppListPageState();
}

class _AppListPageState extends State<AppListPage>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final _scrollController = ScrollController();
  final _appListController = Get.put(AppListController());
  final _returnTopController = Get.find<ReturnTopController>(tag: 'home');
  final _refreshKey = GlobalKey<RefreshIndicatorState>();

  late final bool _checkUpdate = GStorage.checkUpdate;
  AnimationController? _fabAnimationCtr;
  late bool _isFabVisible = true;

  @override
  void initState() {
    super.initState();

    _returnTopController.index.listen((index) {
      if (index == 1 && _scrollController.hasClients) {
        _animateToTop();
      }
    });

    if (_checkUpdate) {
      _fabAnimationCtr = AnimationController(
          vsync: this, duration: const Duration(milliseconds: 300));
      _fabAnimationCtr?.forward();
      _scrollController.addListener(() {
        final ScrollDirection direction =
            _scrollController.position.userScrollDirection;
        if (direction == ScrollDirection.forward) {
          _showFab();
        } else if (direction == ScrollDirection.reverse) {
          _hideFab();
        }
      });
    }
  }

  void _showFab() {
    if (!_isFabVisible) {
      _isFabVisible = true;
      _fabAnimationCtr?.forward();
    }
  }

  void _hideFab() {
    if (_isFabVisible) {
      _isFabVisible = false;
      _fabAnimationCtr?.reverse();
    }
  }

  void _animateToTop() async {
    _scrollController.animToTop();
    _returnTopController.setIndex(999);
    _refreshKey.currentState?.show();
  }

  @override
  void dispose() {
    _scrollController.removeListener(() {});
    _scrollController.dispose;
    _fabAnimationCtr?.dispose();
    Get.delete<AppListController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return _appListController.obx(
      (data) => SmallRefreshIndicator(
        indicatorKey: _refreshKey,
        onRefresh: () async {
          await _appListController.onReload(true);
        },
        child: Scaffold(
          floatingActionButton: _checkUpdate
              ? SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 2),
                    end: const Offset(0, 0),
                  ).animate(CurvedAnimation(
                    parent: _fabAnimationCtr!,
                    curve: Curves.easeInOut,
                  )),
                  child: FrostedFAB(
                    onPressed: () => Get.toNamed('/appUpdate'),
                    tooltip: '更新',
                    child: Icon(
                      Icons.update,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkPrimary
                          : AppTheme.lightPrimary,
                    ),
                  ),
                )
              : null,
          body: AdaptivePage(
            // 应用列表是整行 ListTile，不需要阅读宽度：宽屏铺满，只留页边距。
            // 之前默认 840 居中，1500dp 的平板上左边会先空出 200 多 dp。
            maxWidth: double.infinity,
            // 手机（<600）原样透传，ListTile 自带的横向内边距不变。
            child: ListView.builder(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              itemCount: data!.length,
              itemBuilder: (context, index) => ListTile(
                onTap: () => Get.toNamed('/apk/${data[index].packageName}'),
                leading: data[index].icon != null
                    ? Image.memory(
                        data[index].icon!,
                        height: 40,
                        width: 40,
                        filterQuality: FilterQuality.low,
                      )
                    : null,
                title: Text(data[index].appName),
                subtitle: Text(
                  '${data[index].packageName}\n${data[index].versionName}(${data[index].versionCode})',
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.outline),
                ),
              ),
            ),
          ),
        ),
      ),
      onEmpty: _buildPlaceholder(
        onTap: _appListController.onReload,
        child: const Text('暂无数据'),
      ),
      onError: (error) => _buildPlaceholder(
        onTap: _appListController.onReload,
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
