import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sijia_base_kit/sijia_base_kit.dart';
import 'package:sijia_page_router/sijia_page_router.dart';

import 'base/page_router/page_route_observer.dart';
import 'base/page_router/page_router.dart';

import 'routes_test/route_test_controller.dart';
import 'routes_test/route_test_host.dart';
import 'routes_test/route_test_page.dart';

const String _tag = 'PageRouter';
const String _tag1 = 'FlutterMain';

/// 每个原生 Flutter 页面都有自己的 isolate，读取各自的启动请求。
void main(List<String> args) {
  RouteTestController? controller;
  runZonedGuarded(() async {
    String defaultRouteName = WidgetsFlutterBinding.ensureInitialized().platformDispatcher.defaultRouteName;
    SJLog.d("defaultRouteName=$defaultRouteName", {'args': args}, tag: _tag, tag1: _tag1);
    final host = await RouteTestHost.bootstrap(args);
    // macOS 按窗口创建独立引擎，启动参数由 RouteTestHost 读取。
    SJPageRouter.useSharedEngine = defaultTargetPlatform != TargetPlatform.macOS && defaultRouteName == '/';
    SJPageRouter.hostPageId = host.pageId;
    SJPageRouter.hostPageRouteRequest = host.request;
    final testController = RouteTestController(host);
    SJBaseKit.initialize();
    SJPageRouter.initialize(
      printDebugLog: true,
      pushFlutterPage: testController.pushSharedFlutterPage,
      popFlutterPage: testController.popSharedFlutterPage,
    );
    PageRouteObserver.shared
      ..forwardToNative = false
      ..scheduleBindNavigator(testController.navigatorKey);
    controller = testController;
    host.setRunTestsHandler(() async {
      if (testController.busy) return {'accepted': false, 'reason': 'suite_running'};
      await testController.runAll();
      return {
        'accepted': true, 'runIndex': testController.runIndex, 'passed': testController.passed, 'failed': testController.failed,
        if (host.isMacOS) 'interrupted': testController.interrupted,
      };
    });
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      testController.reportAsyncError(details.exception, details.stack);
    };
    runApp(RouteTestApp(controller: testController));
  }, (error, stack) {
    final current = controller;
    if (current != null) {
      current.reportAsyncError(error, stack);
    } else {
      SJLog.e('bootstrap failed: $error\n$stack', null, tag: _tag, tag1: _tag1);
      runApp(MaterialApp(home: Scaffold(body: SafeArea(child: SelectableText('启动失败：$error')))));
    }
  });
}

class RouteTestApp extends StatelessWidget {
  const RouteTestApp({required this.controller, super.key});

  final RouteTestController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SJ 路由验证',
      debugShowCheckedModeBanner: false,
      // 引擎 defaultRouteName 是原生页面 ID，不是 Navigator 的路由名。
      initialRoute: '/',
      navigatorKey: controller.navigatorKey,
      navigatorObservers: [PageRouteObserver.shared, controller.observer],
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      onGenerateRoute: (settings) {
        if (settings.name != '/') return null;
        return MaterialPageRoute<void>(
          settings: RouteSettings(
            name: settings.name,
            arguments: {PageRouter.kPageIdKey: controller.host.pageId},
          ),
          builder: (_) => RouteTestHome(
            controller: controller,
            pageId: controller.host.pageId,
            pageRouteRequest: controller.host.request,
          ),
        );
      },
    );
  }
}
