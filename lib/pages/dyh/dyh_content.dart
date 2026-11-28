import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../components/common_body.dart';
import '../../pages/dyh/dyh_controller.dart';
import '../../pages/home/return_top_controller.dart';

class DyhContent extends StatefulWidget {
  const DyhContent({
    super.key,
    required this.random,
    required this.type,
    required this.id,
    required this.title,
  });

  final String random;
  final String type;
  final String id;
  final String title;

  @override
  State<DyhContent> createState() => _DyhContentState();
}

class _DyhContentState extends State<DyhContent>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  late final _dyhController = Get.put(
    DyhController(type: widget.type, id: widget.id),
    tag: widget.type + widget.id + widget.random,
  );

  @override
  void initState() {
    super.initState();

    _dyhController.refreshKey = GlobalKey<RefreshIndicatorState>();
    _dyhController.scrollController = ScrollController();
    _dyhController.returnTopController = Get.find<ReturnTopController>(
        tag: widget.id + widget.title + widget.random);

    _dyhController.returnTopController?.index.listen((index) {
      if ((index == 0 && widget.type == 'all') ||
          (index == 1 && widget.type == 'square')) {
        _dyhController.animateToTop();
      }
    });
  }

  @override
  void dispose() {
    _dyhController.scrollController?.dispose();
    Get.delete<DyhController>(
      tag: widget.type + widget.id + widget.random,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // 双栏页不能再套 AdaptiveContent：外层 840 限宽会把两栏挤成 406。
    // commonBody 双栏分支已自算左右 32/24 页边距与 16 栏间距。
    return commonBody(_dyhController, twoColumn: true);
  }
}
