import 'package:flutter/material.dart' hide CarouselController;
import 'package:get/get.dart';

import '../../components/common_body.dart';
import '../../logic/state/loading_state.dart';
import '../../pages/carousel/carousel_controller.dart';
import '../../utils/app_theme.dart';

class CarouselPage extends StatefulWidget {
  const CarouselPage({
    super.key,
    this.isInit,
    this.url,
    this.title,
    this.isHomeCard = false,
  });

  final bool? isInit;
  final String? url;
  final String? title;
  final bool isHomeCard;

  @override
  State<CarouselPage> createState() => _CarouselPageState();
}

class _CarouselPageState extends State<CarouselPage>
    with TickerProviderStateMixin {
  late bool _isInit;
  late String _url;
  late String _title;

  TabController? _tabController;

  @override
  void initState() {
    super.initState();

    _isInit = widget.isInit ?? Get.parameters['isInit'] == '1';
    _url = widget.url ?? Get.parameters['url'] ?? '';
    _title = widget.title ?? Get.parameters['title'] ?? '';
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  /// 混合列表（图标宫格 / 横滑卡 / 动态卡）不做双栏；
  /// commonBody 内部已自算页边距与 840 限宽居中，外层不再套 AdaptiveContent。
  Widget _buildBody(CarouselController controller) {
    return commonBody(controller, isHomeCard: widget.isHomeCard);
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder(
      tag: _url + _title,
      init: CarouselController(isInit: _isInit, url: _url, title: _title)
        ..tabSize.listen((size) {
          _tabController = TabController(length: size, vsync: this);
        }),
      dispose: (state) {
        state.controller?.scrollController?.dispose();
      },
      builder: (controller) => Obx(
        () => controller.loadingState.value is Success
            ? _isInit
                ? Scaffold(
                    appBar: AppTheme.gradientAppBar(
                      context: context,
                      title: Text(controller.pageTitle ?? _title),
                      bottom: controller.iconTabLinkGridCard == null
                          ? const PreferredSize(
                              preferredSize: Size.zero,
                              child: Divider(height: 1),
                            )
                          : TabBar(
                              isScrollable: true,
                              controller: _tabController,
                              tabs: controller.iconTabLinkGridCard!.entities!
                                  .map((item) => Tab(text: item.title))
                                  .toList()),
                    ),
                    body: controller.iconTabLinkGridCard == null
                        ? _buildBody(controller)
                        : TabBarView(
                            controller: _tabController,
                            children: controller.iconTabLinkGridCard!.entities!
                                .map(
                                  (item) => CarouselPage(
                                    isInit: false,
                                    url: item.url,
                                    title: item.title,
                                  ),
                                )
                                .toList()),
                  )
                : _buildBody(controller)
            : _isInit
                ? Scaffold(
                    appBar: AppTheme.gradientAppBar(context: context),
                    body: _buildBody(controller),
                  )
                : _buildBody(controller),
      ),
    );
  }
}
