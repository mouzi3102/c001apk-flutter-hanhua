import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart' hide Response, FormData;

import '../../logic/model/feed/data_list_model.dart';
import '../../logic/model/feed/datum.dart';
import '../../logic/model/login/login_response.dart';
import '../../logic/network/network_repo.dart';
import '../../logic/state/loading_state.dart';
import '../../pages/common/common_controller.dart';
import '../../pages/noitfication/notification_controller.dart';
import '../../utils/emoji_text_controller.dart';
import '../../utils/extensions.dart';

class ChatController extends CommonController {
  ChatController({
    required this.ukey,
  });

  final String ukey;

  late final editingController = EmojiTextEditingController();
  RxBool showEmojiPanel = false.obs;

  @override
  Future<LoadingState> customGetData() {
    return NetworkRepo.messageOperation('/v6/message/chat',
        ukey: ukey, page: page, firstItem: firstItem, lastItem: lastItem);
  }

  @override
  void onInit() {
    super.onInit();
    onGetData();
  }

  @override
  List<Datum>? handleResponse(List<Datum> dataList) {
    return dataList.reversed.toList();
  }

  Future<void> onGetImageUrl(dynamic id) async {
    try {
      await NetworkRepo.getImageUrl(id: id);
    } on DioException catch (e) {
      if (e.response?.statusCode == 302) {
        String? imageUrl = e.response?.headers['Location']?.firstOrNull;
        if (!imageUrl.isNullOrEmpty) {
          List<Datum> dataList = (loadingState.value as Success).response;
          dataList = dataList.map((data) {
            if (data.id == id) {
              return data..messagePic = imageUrl;
            } else {
              return data;
            }
          }).toList();
          loadingState.value = LoadingState.success(dataList);
        }
      } else {
        debugPrint(e.toString());
      }
    }
  }

  Future<void> onDeleteMsg(dynamic id) async {
    try {
      Response response =
          await NetworkRepo.deleteMsg('/v6/message/delete', ukey: ukey, id: id);
      LoginResponse data = LoginResponse.fromJson(response.data);
      if (!data.message.isNullOrEmpty) {
        SmartDialog.showToast(data.message!);
      } else if (data.data != null) {
        List<Datum> dataList = (loadingState.value as Success).response;
        dataList = dataList.where((data) => data.id != id).toList();
        loadingState.value = LoadingState.success(dataList);
        SmartDialog.showToast(data.data!);
      }
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> onSendMessage(dynamic uid, {String? pic}) async {
    try {
      SmartDialog.showLoading(msg: '正在发送');
      Response response = await NetworkRepo.sendMessage(
        uid: uid,
        data: FormData.fromMap(
          {
            'message': editingController.outboundText,
            if (pic != null) 'message_pic': pic,
          },
        ),
      );
      DataListModel data = DataListModel.fromJson(response.data);
      if (!data.message.isNullOrEmpty) {
        SmartDialog.dismiss();
        SmartDialog.showToast(data.message!);
      } else {
        SmartDialog.dismiss();
        List<Datum> dataList = loadingState.value is Success
            ? (loadingState.value as Success).response
            : <Datum>[];
        // 入列前把可能残留的输入侧 PUA 占位字符解码回 `[名字]`，
        // 交给 htmlText 统一做表情出图；纯文本经过 decode 保持不变。
        final List<Datum> appended = (data.data ?? <Datum>[]).map((item) {
          if (!item.message.isNullOrEmpty) {
            item.message = EmojiCodec.decode(item.message!);
          }
          return item;
        }).toList();
        dataList = appended + dataList;
        loadingState.value = LoadingState.success(dataList);
        editingController.clear();
        // 会话列表是常驻的（Get.put 不随页面销毁），发完消息必须让它重新拉一次，
        // 否则退回「私信」菜单看到的还是发送前的那句预览和时间。
        _refreshConversationList();
        await Future.delayed(const Duration(milliseconds: 500));
        await animateToTop();
      }
    } catch (e) {
      SmartDialog.dismiss();
      debugPrint(e.toString());
    }
  }

  /// 让「私信」列表刷新：重新拉第一页，会话预览、时间、未读角标一起更新。
  ///
  /// 只刷新真正挂着的列表（它自己的 tag 是 NotificationType.MESSAGE.name）；
  /// 从其他入口进聊天的场景下没注册，就直接跳过。
  void _refreshConversationList() {
    const tag = 'MESSAGE';
    if (!Get.isRegistered<NotificationController>(tag: tag)) {
      return;
    }
    final controller = Get.find<NotificationController>(tag: tag);
    controller.onReset();
    controller.onGetData();
  }

  void setShowEmoji(bool showEmojiPanel) {
    this.showEmojiPanel.value = showEmojiPanel;
  }
}
