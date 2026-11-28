import 'dart:io';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:window_manager/window_manager.dart';

import 'components/app_background.dart';
import 'components/custom_toast.dart';
import 'constants/constants.dart';
import 'logic/network/request.dart';
import 'logic/refresh_adaptive.dart';
import 'router/app_pages.dart';
import 'utils/app_theme.dart';
import 'utils/storage_util.dart';
import 'utils/utils.dart';

/// 首帧之后再决定屏幕方向。
///
/// 为什么不能放在 runApp 之前：`platformDispatcher.views.first.physicalSize`
/// 在部分 Android 设备上首帧前仍是 0×0，shortestSide 算出来是 0，
/// 就会被判成手机而锁竖屏 —— 表现就是平板上怎么转都不横。
/// 这里等引擎把真实尺寸报上来再设，且带重试，避免偶发的空尺寸。
Future<void> _applyOrientationWhenReady() async {
  if (Utils.isDesktop) return;
  for (var i = 0; i < 30; i++) {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    final view = views.isEmpty ? null : views.first;
    final size = view?.physicalSize ?? Size.zero;
    final dpr = view?.devicePixelRatio ?? 0;
    if (size.shortestSide > 0 && dpr > 0) {
      // 按持久化档位重放：0 跟随系统（平板四向 / 手机竖屏），1 竖屏，2 横屏
      await Utils.applyPreferredOrientation(GStorage.screenOrientation);
      return;
    }
    await Future.delayed(const Duration(milliseconds: 100));
  }
  // 尺寸始终拿不到时不做任何锁定：宁可跟随系统，也别误锁竖屏。
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 方向锁交给 _applyOrientationWhenReady()，在首帧后按真实尺寸决定：
  // 平板放开四向、手机锁竖屏。见该函数的注释。

  if (Utils.isDesktop) {
    await windowManager.ensureInitialized();
    WindowOptions windowOptions = WindowOptions(
      minimumSize: const Size(400, 700),
      center: true,
      skipTaskbar: false,
      title: 'c001apk',
      titleBarStyle:
          Platform.isMacOS ? TitleBarStyle.hidden : TitleBarStyle.normal,
    );
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  await GStorage.init();
  HttpOverrides.global = CustomHttpOverrides();

  if (Platform.isAndroid || Platform.isIOS) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemStatusBarContrastEnforced: false,
      statusBarBrightness: GStorage.getBrightness(),
      systemNavigationBarIconBrightness: GStorage.getBrightness(),
    ));
  }

  Request();
  runApp(const C001APKAPP());
  unawaited(_applyOrientationWhenReady());
}

class C001APKAPP extends StatelessWidget {
  const C001APKAPP({super.key});

  @override
  Widget build(BuildContext context) {
    double fontScale =
        GStorage.settings.get(SettingsBoxKey.fontScale, defaultValue: 1.0);
    return GetMaterialApp(
      title: 'c001apk',
      // 补上中文本地化：系统文本选择菜单（复制/分享/全选 等）随之为中文
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [
        Locale('zh', 'CN'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: GStorage.getThemeMode(),
      getPages: AppPages.getPages,
      initialRoute: '/',
      builder: (BuildContext context, Widget? child) {
        return FlutterSmartDialog(
          toastBuilder: (String msg) => CustomToast(msg: msg),
          child: MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(fontScale)),
            // 全局单层静态背景（渐变基座）：任意路由（含压栈页）可见。
            child: Stack(
              children: [
                const AppBackground(),
                RefreshAdaptive(
                  child: child!,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class CustomHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)..userAgent = GStorage.userAgent;
  }
}
