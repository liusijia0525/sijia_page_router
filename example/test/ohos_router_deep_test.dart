import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sijia_base_kit/sijia_base_kit.dart' show SJBaseKit;
import 'package:sijia_page_router/page_route_plugin/page_route_plugin.dart';
import 'package:sijia_page_router/sijia_page_router.dart';
import 'package:sijia_page_router_example/base/page_router/page_route_observer.dart';
import 'package:sijia_page_router_example/main.dart' show RouteTestApp;
import 'package:sijia_page_router_example/routes_test/route_test_controller.dart';
import 'package:sijia_page_router_example/routes_test/route_test_host.dart';

// Start RouterTestRootAbility with sjDeepTest, sjRouterAutoRun and
// SJ_ROUTER_ENGINE_MODE. The HDC driver handles Home, Back and Ark GC.
void main(List<String> args) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return;
  _OhosSuite? current;
  runZonedGuarded(() async {
    final binding = WidgetsFlutterBinding.ensureInitialized();
    final host = await RouteTestHost.bootstrap(args);
    SJPageRouter.useSharedEngine = binding.platformDispatcher.defaultRouteName == '/';
    SJPageRouter.hostPageId = host.pageId;
    SJPageRouter.hostPageRouteRequest = host.request;
    final suite = _OhosSuite(host);
    current = suite;
    SJBaseKit.initialize();
    SJPageRouter.initialize(
      printDebugLog: true,
      pushFlutterPage: suite.pushSharedFlutterPage,
      popFlutterPage: suite.popSharedFlutterPage,
    );
    PageRouteObserver.shared
      ..forwardToNative = false
      ..scheduleBindNavigator(suite.navigatorKey);
    host.setRunTestsHandler(() async {
      if (suite.busy) return {'accepted': false, 'reason': 'suite_running'};
      await suite.runAll();
      return {'accepted': true, 'runIndex': suite.runIndex, 'passed': suite.passed, 'failed': suite.failed};
    });
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      suite.reportAsyncError(details.exception, details.stack);
    };
    runApp(RouteTestApp(controller: suite));
  }, (error, stack) {
    debugPrintSynchronously('[RouterOhosError] $error\n$stack');
    current?.reportAsyncError(error, stack);
  });
}

class _OhosSuite extends RouteTestController {
  _OhosSuite(super.host);

  bool get shared => SJPageRouter.useSharedEngine;

  @override
  List<RouteTestCase> get cases => [
        RouteTestCase('ohos.navigation', '导航通道必须返回有效响应', true, _navigation),
        RouteTestCase('ohos.resume', '后台恢复与根宿主身份', true, _resume),
        for (final kind in ['ability', 'entry']) RouteTestCase('ohos.identity.$kind', '$kind 引擎、首帧和宿主切换', true, () => _identity(kind)),
        ...super.cases,
        RouteTestCase('ohos.ownership', '压力结束后的引擎和页面归属', true, _ownership),
      ];

  void _check(bool passed, String name, [Map<String, dynamic> details = const {}]) {
    final row = {'case': currentCase, 'runIndex': runIndex, 'name': name, 'passed': passed, ...details};
    checks.add(row);
    host.event('check', row);
  }

  bool _owner(Map state, String id) => shared
      ? state['sharedEngineOwnerId'] == id && state['sharedEngineDisplayingUI'] == true && SJPageRouter.hostPageId == id
      : (state['sharedEnginePageIds'] as List).isEmpty && SJPageRouter.hostPageId == host.pageId;

  bool _root(Map state) =>
      state['topId'] == host.pageId &&
      state['engineInstanceCount'] == 1 &&
      _owner(state, host.pageId) &&
      ['engineIds', 'managerPageIds', 'managerEnginePageIds'].every((key) => listEquals(state[key] as List, [host.pageId]));

  Future<void> _navigation() async {
    // SystemChannels.navigation is optional and accepts an empty reply after an ArkTS exception.
    const channel = MethodChannel('flutter/navigation', JSONMethodCodec());
    for (final method in ['selectMultiEntryHistory', 'selectSingleEntryHistory']) {
      final reply = await channel.invokeMethod<Object?>(method).timeout(const Duration(seconds: 3));
      _check(reply == null, '导航历史模式收到显式成功响应', {'method': method});
    }
    _check(_root(await snapshot()), '历史模式切换未改变宿主或路由栈');
  }

  Future<void> _resume() async {
    final before = await snapshot();
    final start = (before['nativeEvents'] as List).length;
    final states = <String>[];
    final listener = AppLifecycleListener(onStateChange: (s) => states.add(s.name));
    try {
      host.event('device.background.request', {'sessionId': before['sessionId']});
      await waitFor('Ability background then foreground', () async {
        final events = ((await snapshot())['nativeEvents'] as List)
            .skip(start)
            .whereType<Map>()
            .where((e) => e['pageId'] == host.pageId && e['event'] == 'ohos.callback.ability')
            .map((e) => e['foreground'])
            .toList();
        final hidden = events.indexOf(false);
        final paused = states.indexOf('paused');
        return hidden >= 0 && events.skip(hidden + 1).contains(true) && hostLifecycle == 'appear' &&
            paused >= 0 && states.skip(paused + 1).contains('resumed');
      }, timeout: const Duration(seconds: 45));
      final after = await snapshot();
      final paused = states.indexOf('paused');
      _check(paused >= 0 && states.skip(paused + 1).contains('resumed'), 'Flutter 实际暂停与恢复', {'states': states});
      _check(_root(after) && before['sessionId'] == after['sessionId'], '恢复原根宿主和引擎', {'shared': shared, 'sessionId': after['sessionId']});
    } finally {
      listener.dispose();
    }
  }

  Future<void> _identity(String kind) async {
    final root = host.pageId;
    final marker = token('identity-$kind');
    final url = 'sijia://flutter/test/$marker';
    final request =
        SJPageRouteRequest(url: url, fromPageId: root, fromFuncId: marker, body: {'ohosHost': kind, 'childAction': 'hold', 'token': marker, 'autoTest': true});
    // Force a physical container in both modes; normal Flutter URLs can push locally.
    await SJPageRoutePlugin.shared.open(request).timeout(const Duration(seconds: 8));
    String? child;
    try {
      late Map state;
      Map? frame;
      await waitFor('Native $kind and child first frame', () async {
        state = await snapshot();
        child = (state['pages'] as List).whereType<Map>().where((p) => p['url'] == url).firstOrNull?['pageId'] as String?;
        frame = (state['dartEvents'] as List).whereType<Map>().where((e) => e['url'] == url && e['event'] == 'page.firstFrame').firstOrNull;
        return child != null && child != root && state['topId'] == child && frame != null && _owner(state, child!);
      });
      final native = kind == 'ability' ? 'flutter' : 'entry';
      final isolate = frame!['isolateId'];
      _check((state['nativeEvents'] as List).whereType<Map>().any((e) => e['pageId'] == child && e['event'] == 'ohos.$native.appear'), '真实宿主可见');
      _check(state['engineInstanceCount'] == (shared ? 1 : 2), '原生引擎实例数', {'shared': shared, 'instances': state['engineInstanceCount']});
      _check(setEquals((state['managerEnginePageIds'] as List).toSet(), {root, child}) && _owner(state, child!), '根与子宿主均登记且渲染归属正确');
      _check(frame!['pageId'] == child && isolate != null && host.isolateId != null && (isolate == host.isolateId) == shared, '首帧 isolate 归属',
          {'pageId': child, 'rootIsolate': host.isolateId, 'childIsolate': isolate});
      _check((await SJPageRouter.getPageInfo(child!))['pageId'] == child, '按 ID 查询真实子宿主');
    } finally {
      if (child != null && child != root) {
        SJPageRouter.close(pageId: child, animated: false);
      } else {
        SJPageRouter.closeForPageURL(pageURL: url, animated: false);
      }
      await waitFor('Root owns view again', () async => _root(await snapshot()) && hostLifecycle == 'appear');
      await host.diagnostic('collect');
      await waitFor('Closed host and engine weak references', () async {
        final value = await snapshot();
        return ['controllerAliveIds', 'engineAliveIds'].every((key) => listEquals(value[key] as List, [root]));
      });
    }
    final closed = await snapshot();
    _check((closed['dartEvents'] as List).whereType<Map>().where((e) => e['pageId'] == child && e['event'] == 'lifecycle.destroy').length == 1,
        '子页 Dart destroy 仅一次');
    _check((await SJPageRouter.getPageInfo(child!)).isEmpty && _root(closed), '关闭后子页不可查询且根宿主恢复');
  }

  Future<void> _ownership() async {
    final state = await host.diagnostic('collect');
    final records = (state['engineRecords'] as List).cast<Map>();
    final root = records.where((r) => r['pageId'] == host.pageId);
    _check(_root(state) && root.length == 1 && root.single['attached'] == true, '根引擎仍挂载');
    final removed = records.where((r) => r['pageId'] != host.pageId);
    _check(shared ? removed.isEmpty : removed.isNotEmpty && removed.every((r) => r['destroyCount'] == 1 && r['alive'] == false && r['attached'] == false),
        '共享引擎未重建或独立引擎逐一释放', {'shared': shared, 'created': state['engineCreated'], 'destroyed': state['engineDestroyed']});
    _check(['controllerAliveIds', 'engineAliveIds'].every((key) => listEquals(state[key] as List, [host.pageId])), '压力结束后弱引用仅根存活');
  }
}
