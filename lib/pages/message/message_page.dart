import 'package:flutter/material.dart';
import '../../components/app_loading_indicator.dart';
import 'package:get/get.dart' hide Response;

import '../../components/adaptive_layout.dart';
import '../../components/cards/message_first_card.dart';
import '../../../components/small_refresh_indicator.dart';
import '../../components/cards/message_header_card.dart';
import '../../components/cards/message_second_card.dart';
import '../../components/cards/message_third_card.dart';
import '../../components/footer.dart';
import '../../components/item_card.dart';
import '../../logic/model/feed/datum.dart';
import '../../logic/state/loading_state.dart';
import '../../pages/message/message_controller.dart';
import '../../pages/noitfication/notification_page.dart';
import '../../utils/app_theme.dart';
import '../../utils/breakpoints.dart';
import '../../utils/extensions.dart';
import '../../utils/global_data.dart';
import '../../utils/storage_util.dart';

class MessagePage extends StatefulWidget {
  const MessagePage({super.key});

  @override
  State<MessagePage> createState() => _MessagePageState();
}

class _MessagePageState extends State<MessagePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  final _backgroundList = [
    0xFF2196f3,
    0xFF00bcd4,
    0xFF4caf50,
    0xFFf44336,
    0xFFff9800,
  ];
  final _titleList = ['@我的动态', '@我的评论', '我收到的赞', '好友关注', '私信'];
  final _iconList = [
    Icons.alternate_email,
    Icons.message_outlined,
    Icons.thumb_up_alt_outlined,
    Icons.person_add_outlined,
    Icons.mail_outline,
  ];
  late final MessageController _messageController =
      Get.put(MessageController());

  bool _isRefreshing = false;

  @override
  void dispose() {
    _messageController.scrollController?.dispose();
    Get.delete<MessageController>();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (GlobalData().isLogin) {
      _onRefresh();
    }
  }

  Future<void> _onRefresh() async {
    _messageController.onReset();
    await _messageController.getProfile();
    await _messageController.checkCount();
    await _messageController.onGetData();
    _isRefreshing = false;
  }

  Widget _buildMessage(LoadingState loadingState) {
    switch (loadingState) {
      case Empty():
        return SliverToBoxAdapter(
          child: Container(
            height: 80,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(10.0),
            child: const Text('暂无数据'),
          ),
        );
      case Error():
        return SliverToBoxAdapter(
          child: GestureDetector(
            onTap: () {
              _messageController
                  .setLoadingState(loadingState = LoadingState.loading());
              _onRefresh();
            },
            child: Container(
              height: 80,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(10.0),
              child: Text(loadingState.errMsg),
            ),
          ),
        );
      case Success():
        List<Datum> dataList = loadingState.response as List<Datum>;
        final bodyInset = Breakpoints.bodyInsetOf(context, compact: 10);
        return SliverPadding(
          padding: EdgeInsets.only(left: bodyInset, right: bodyInset, bottom: 10),
          sliver: SliverList.separated(
            itemCount: dataList.length + 1,
            itemBuilder: (_, index) {
              if (index == dataList.length) {
                if (!_isRefreshing &&
                    !_messageController.isEnd &&
                    !_messageController.isLoading) {
                  _messageController.onGetData(false);
                }
                return Obx(() =>
                    footerWidget(_messageController.footerState.value, () {
                      _messageController.isEnd = false;
                      _messageController.setFooterState(LoadingState.loading());
                      _messageController.onGetData(false);
                    }));
              } else {
                return itemCard(
                  dataList[index],
                  onBlock: _messageController.onBlock,
                  onDeleteNoti: (id) {
                    _messageController.postLikeDeleteFollow(
                      id,
                      null,
                      isNoti: true,
                    );
                  },
                );
              }
            },
            separatorBuilder: (_, index) =>
                SizedBox(height: Breakpoints.cardGapOf(context)),
          ),
        );
    }
    return SliverToBoxAdapter(
      child: Container(
        height: 80,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(10.0),
        child: const AppLoadingIndicator(),
      ),
    );
  }

  /// 顶部 5 个通知入口卡片；宽屏（>=1000dp）在 Row 里一行 5 列，
  /// 窄屏仍按纵向列表排列。
  Widget _thirdEntryCard(int index) {
    return Obx(
      () => messageThirdCard(
        context,
        _backgroundList[index],
        _iconList[index],
        _titleList[index],
        _messageController.thirdList.getOrNull(index),
        () {
          if (GlobalData().isLogin) {
            Get.toNamed('/notification',
                arguments: {'type': NotificationType.values[index]});
            int? count = _messageController.thirdList.getOrNull(index);
            if (count != null && count > 0) {
              _messageController.thirdList[index] = null;
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appBarGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [AppTheme.darkBg, AppTheme.darkBgGradientEnd]
          : [AppTheme.lightBgGradientStart, AppTheme.lightBgGradientEnd],
    );
    final titleColor = isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary;
    // 宽屏（>=1000dp）5 个入口一行排开；其余宽度保持纵向列表。
    final entryRow = Breakpoints.isTwoPane(context);
    final bodyInset = Breakpoints.bodyInsetOf(context, compact: 10);
    final cardGap = Breakpoints.cardGapOf(context);
    final columnGap = Breakpoints.columnGapOf(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的'),
        automaticallyImplyLeading: false,
        flexibleSpace: Container(
          decoration: BoxDecoration(gradient: appBarGradient),
        ),
        titleTextStyle: TextStyle(
          color: titleColor,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        actions: [
          IconButton(
            onPressed: () => Get.toNamed('/settings'),
            icon: Icon(Icons.settings_outlined, color: titleColor),
            tooltip: '设置',
          ),
        ],
      ),
      body: Column(
        children: [
          AdaptivePage(
            child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: Breakpoints.bodyInsetOf(context, compact: 12),
                  vertical: 8),
              child: Obx(
                () => MessageHeaderCard(
                  userInfo: _messageController.userInfo.value,
                  onLogin: () async {
                    if ((await Get.toNamed('/login')) == true) {
                      _onRefresh();
                    }
                  },
                  onLogout: () {
                    showDialog(
                        context: context,
                        builder: (context) {
                          return AlertDialog(
                            title: const Text('确定退出登录？'),
                            actions: [
                              TextButton(
                                onPressed: () => Get.back(),
                                child: const Text('取消'),
                              ),
                              TextButton(
                                onPressed: () {
                                  _messageController.firstList.clear();
                                  _messageController.thirdList.clear();

                                  GStorage.setUid('');
                                  GStorage.setUsername('');
                                  GStorage.setToken('');
                                  GStorage.setUserAvatar('');
                                  GStorage.setLevel(0);
                                  GStorage.setExp(0);
                                  GStorage.setNextExp(1);
                                  GStorage.setIsLogin(false);
                                  _messageController
                                      .setLoadingState(LoadingState.loading());
                                  _messageController
                                      .setFooterState(LoadingState.empty());
                                  Get.back();
                                  Get.forceAppUpdate();
                                },
                                child: const Text('确定'),
                              ),
                            ],
                          );
                        });
                  },
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: SmallRefreshIndicator(
              onRefresh: () async {
                if (GlobalData().isLogin) {
                  _isRefreshing = true;
                  await _onRefresh();
                } else {
                  return Future.value();
                }
              },
              child: AdaptivePage(
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    if (entryRow) ...[
                      SliverPadding(
                        padding: EdgeInsets.only(
                            left: bodyInset,
                            right: bodyInset,
                            top: 10,
                            bottom: 10),
                        sliver: SliverToBoxAdapter(
                          child: Obx(
                            () => messageFirstCard(
                              GlobalData().isLogin,
                              context,
                              _messageController.firstList,
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.only(
                            left: bodyInset,
                            right: bodyInset,
                            top: 0,
                            bottom: 10),
                        sliver: SliverToBoxAdapter(
                          child:
                              messageSeconfCard(GlobalData().isLogin, context),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.only(
                            left: bodyInset,
                            right: bodyInset,
                            top: 0,
                            bottom: 10),
                        sliver: SliverToBoxAdapter(
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var i = 0; i < 5; i++) ...[
                                  if (i > 0) SizedBox(width: columnGap),
                                  Expanded(child: _thirdEntryCard(i)),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ] else
                      SliverPadding(
                        padding: EdgeInsets.only(
                            left: bodyInset,
                            right: bodyInset,
                            top: 10,
                            bottom: 10),
                        sliver: SliverList.separated(
                          itemCount: 7,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Obx(
                                () => messageFirstCard(
                                  GlobalData().isLogin,
                                  context,
                                  _messageController.firstList,
                                ),
                              );
                            } else if (index == 1) {
                              return messageSeconfCard(
                                  GlobalData().isLogin, context);
                            } else {
                              return _thirdEntryCard(index - 2);
                            }
                          },
                          separatorBuilder: (_, __) =>
                              SizedBox(height: cardGap),
                        ),
                      ),
                    if (GlobalData().isLogin)
                      Obx(() =>
                          _buildMessage(_messageController.loadingState.value)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
