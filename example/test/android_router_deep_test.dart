import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sijia_base_kit/sijia_base_kit.dart' show SJBaseKit;
import 'package:sijia_page_router/page_route_plugin/page_route_plugin.dart';
import 'package:sijia_page_router/sijia_page_router.dart';
import 'package:sijia_page_router_example/base/page_router/page_route_observer.dart';
import 'package:sijia_page_router_example/main.dart' show RouteTestApp;
import 'package:sijia_page_router_example/routes_test/route_test_controller.dart';
import 'package:sijia_page_router_example/routes_test/route_test_host.dart';

// Build this target only for device runs. MyMainActivity still selects the
// engine mode, and only the root with SJ_ROUTER_AUTORUN starts the suite.
// The device driver starts Settings at [RouterDeepBackground], then returns
// to the existing task. A fresh process is required for each engine mode.
void main(List<String> args) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return;
  RouteTestController? current;
  runZonedGuarded(() async {
    final binding = WidgetsFlutterBinding.ensureInitialized();
    final host = await RouteTestHost.bootstrap(args);
    SJPageRouter.useSharedEngine = binding.platformDispatcher.defaultRouteName == '/';
    SJPageRouter.hostPageId = host.pageId;
    SJPageRouter.hostPageRouteRequest = host.request;
    final controller = _AndroidSuite(host);
    current = controller;
    SJBaseKit.initialize();
    SJPageRouter.initialize(
      printDebugLog: true,
      pushFlutterPage: controller.pushSharedFlutterPage,
      popFlutterPage: controller.popSharedFlutterPage,
    );
    PageRouteObserver.shared
      ..forwardToNative = false
      ..scheduleBindNavigator(controller.navigatorKey);
    host.setRunTestsHandler(() async {
      if (controller.busy) return {'accepted': false, 'reason': 'suite_running'};
      await controller.runAll();
      return {'accepted': true, 'runIndex': controller.runIndex, 'passed': controller.passed, 'failed': controller.failed};
    });
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      controller.reportAsyncError(details.exception, details.stack);
    };
    runApp(RouteTestApp(controller: controller));
  }, (error, stack) {
    debugPrintSynchronously('[RouterDeepError] $error\n$stack');
    current?.reportAsyncError(error, stack);
  });
}

class _AndroidSuite extends RouteTestController {
  _AndroidSuite(super.host);

  bool get shared => SJPageRouter.useSharedEngine;

  @override
  List<RouteTestCase> get cases => [
        RouteTestCase('android.engineIdentity', '宿主切换与引擎身份', true, _engineIdentity),
        RouteTestCase('android.duplicateIds', '同名路由的定向回调和移除', true, _duplicateIds),
        RouteTestCase('android.windowGuard', '不支持的窗口请求不改变页面栈', true, _windowGuard),
        RouteTestCase('android.deviceResume', '真实前后台切换', true, _deviceResume),
        ...super.cases,
        RouteTestCase('android.finalOwnership', '压力测试后宿主和引擎归属', true, _finalOwnership),
      ];

  void _check(bool passed, String name, [Map<String, dynamic> evidence = const {}]) {
    final row = {'runIndex': runIndex, 'case': currentCase, 'name': name, 'passed': passed, ...evidence};
    checks.add(row);
    host.event('check', row);
  }

  bool _rootOnly(Map state) =>
      state['topId'] == host.pageId &&
      state['engineInstanceCount'] == 1 &&
      listEquals(state['engineIds'] as List, [host.pageId]) &&
      listEquals(state['managerPageIds'] as List, [host.pageId]);

  bool _owns(Map state, String pageId) => shared
      ? state['sharedEngineOwnerId'] == pageId && state['sharedEngineDisplayingUI'] == true && SJPageRouter.hostPageId == pageId
      : (state['sharedEnginePageIds'] as List).isEmpty && SJPageRouter.hostPageId == host.pageId;

  Future<void> _engineIdentity() async {
    final root = await snapshot();
    _check(_rootOnly(root) && _owns(root, host.pageId), '根页面与运行模式一致', {'shared': shared, 'sessionId': root['sessionId']});
    final marker = token('engine');
    final url = 'sijia://flutter/test/$marker';
    // A native container is required even in shared mode to test view handoff.
    await SJPageRoutePlugin.shared
        .open(SJPageRouteRequest(
          url: url,
          fromPageId: host.pageId,
          fromFuncId: marker,
          body: {'token': marker, 'androidHost': 'activity', 'childAction': 'hold', 'autoTest': true},
        ))
        .timeout(const Duration(seconds: 8));
    String? child;
    try {
      late Map state;
      Map? frame;
      await waitFor('Flutter child first frame and active host', () async {
        state = await snapshot();
        child = (state['pages'] as List).whereType<Map>().where((p) => p['url'] == url).firstOrNull?['pageId'] as String?;
        frame = (state['dartEvents'] as List).whereType<Map>().where((e) => e['event'] == 'page.firstFrame' && e['url'] == url).firstOrNull;
        return child != null && child != host.pageId && state['topId'] == child && frame != null && _owns(state, child!);
      });
      final isolate = frame!['isolateId'];
      _check(state['engineInstanceCount'] == (shared ? 1 : 2), '两个真实宿主的 FlutterEngine 实例数', {
        'shared': shared,
        'instances': state['engineInstanceCount'],
        'child': child,
        'root': host.pageId,
      });
      _check(frame!['pageId'] == child && isolate != null && host.isolateId != null && (isolate == host.isolateId) == shared, '子页首帧和根 isolate 身份符合引擎模式',
          {'rootIsolate': host.isolateId, 'childIsolate': isolate});
      _check(_owns(state, child!), '当前渲染宿主与引擎归属匹配');
    } finally {
      SJPageRouter.closeForPageURL(pageURL: url, animated: false);
      await waitFor('Root reattached', () async {
        final now = await snapshot();
        return _rootOnly(now) && _owns(now, host.pageId) && hostLifecycle == 'appear';
      });
    }
    final closed = await snapshot();
    _check((closed['dartEvents'] as List).whereType<Map>().where((e) => e['pageId'] == child && e['event'] == 'lifecycle.destroy').length == 1,
        '关闭子宿主只交付一次 Dart onDestroy');
    if (!shared) {
      final records = (closed['engineRecords'] as List).whereType<Map>().where((e) => e['pageId'] == child);
      _check(records.length == 1 && records.single['destroyCount'] == 1, '独立子引擎只销毁一次');
    }
    // A detached engine may still be weakly reachable. Do not carry that
    // transient state into the baseline of the next native route test.
    late Map<String, dynamic> collected;
    await waitFor('Release child references before the next route', () async {
      collected = await host.diagnostic('collect');
      return listEquals(collected['controllerAliveIds'] as List, [host.pageId]) &&
          (shared || listEquals(collected['engineAliveIds'] as List, [host.pageId]));
    });
    _check(_rootOnly(collected) && _owns(collected, host.pageId), '回收后基线仅保留根宿主', {
      'beforeGc': closed['engineAliveIds'],
      'afterGc': collected['engineAliveIds'],
      'controllers': collected['controllerAliveIds'],
    });
  }

  final _receipts = <String, List<String>>{};

  @override
  void receiveResult(SJPageRouteRequest request, String name, Map? info, {required String pageId}) {
    final id = request.fromFuncId;
    final receipts = _receipts[id];
    if (receipts == null) {
      super.receiveResult(request, name, info, pageId: pageId);
      return;
    }
    receipts.add(pageId);
    _check(receipts.length == 1 && pageId == request.fromPageId && name == 'target' && info?['token'] == id, '同名路由 onResult 接收者和请求逐一匹配',
        {'receiver': pageId, 'token': id});
  }

  Future<void> _duplicateIds() async {
    const name = '/internal/same-name';
    final first = internalRoute(name);
    final second = internalRoute(name);
    final a = PageRouteObserver.parsePageId(first);
    final b = PageRouteObserver.parsePageId(second);
    final baseline = [...observer.names];
    Future<Map<String, dynamic>?> push(MaterialPageRoute<Map<String, dynamic>> route) => navigator.push(route);
    Future<void> settled(TransitionRoute<dynamic> route, String id) async {
      await waitFor('First frame $id', () => readyInternalIds.contains(id) && route.isCurrent && route.animation?.status == AnimationStatus.completed);
      await observer.flush();
    }

    try {
      final removed = push(first);
      await settled(first, a);
      final popped = push(second);
      await settled(second, b);
      _check(a.isNotEmpty && b.isNotEmpty && a != b && listEquals(observer.names, [...baseline, name, name]), '同名路由持有不同页面 ID');
      for (final id in [b, a]) {
        final key = token('receiver');
        _receipts[key] = [];
        await SJPageRouter.sendPageRouteRespond(
          pageRouteRequest: SJPageRouteRequest(url: 'sijia://flutter/test', fromPageId: id, fromFuncId: key),
          name: 'target',
          info: {'token': key},
        );
        _check(listEquals(_receipts[key], [id]), '仅指定页面收到回调', {'id': id});
        _check((await SJPageRouter.getHostPageInfo(id))['pageId'] == host.pageId, '按 ID 查询同一宿主', {'id': id});
      }
      navigator.removeRoute(first, <String, dynamic>{'id': a});
      _check((await removed.timeout(const Duration(seconds: 5)))?['id'] == a, '中间页移除结果独立交付');
      await waitFor('Dispose lower route', () => disposedInternalIds.contains(a));
      final state = await snapshot();
      _check((await SJPageRouter.getHostPageInfo(a)).isEmpty, '已移除 ID 不再指向宿主');
      _check(second.isCurrent && (await SJPageRouter.getHostPageInfo(b))['pageId'] == host.pageId, '同名顶部页面保留');
      final own = (state['pages'] as List).cast<Map>().single;
      _check(_rootOnly(state) && listEquals(own['routes'] as List, [...baseline, name]), '原生路由表只移除目标页面');
      navigator.pop(<String, dynamic>{'id': b});
      _check((await popped.timeout(const Duration(seconds: 5)))?['id'] == b, '栈顶页返回结果不串线');
      await waitFor('Dispose upper route', () => disposedInternalIds.contains(b));
      await observer.flush();
      _check(listEquals(observer.names, baseline) && (await SJPageRouter.getHostPageInfo(b)).isEmpty, '同名页面关闭后恢复路由表');
    } finally {
      if (second.isActive) navigator.removeRoute(second);
      if (first.isActive) navigator.removeRoute(first);
    }
  }

  Future<void> _windowGuard() async {
    final request = SJPageRouteRequest(url: 'sijia://flutter/test');
    var rejected = false;
    try {
      await SJPageRouter.openWindow(request);
    } on UnsupportedError {
      rejected = true;
    }
    _check(rejected && request.fromPageId == null, 'Android 拒绝 openWindow 且不修改请求');
    _check(_rootOnly(await snapshot()) && !navigator.canPop(), '拒绝后不创建页面或引擎');
  }

  Future<void> _deviceResume() async {
    final events = <String>[];
    final listener = AppLifecycleListener(onStateChange: (s) => events.add(s.name));
    try {
      final session = (await snapshot())['sessionId'];
      debugPrintSynchronously('[RouterDeepBackground] $session');
      await waitFor('Device pause and resume', () {
        final paused = events.indexOf('paused');
        return paused >= 0 && events.skip(paused + 1).contains('resumed');
      }, timeout: const Duration(seconds: 60));
      _check(events.contains('hidden') && events.indexOf('hidden') < events.indexOf('paused'), '系统进入后台后恢复', {'states': events});
      await waitFor('Host visible after resume', () => hostLifecycle == 'appear');
      final state = await snapshot();
      _check(_rootOnly(state) && _owns(state, host.pageId) && state['sessionId'] == session, '恢复后仍在原会话与根引擎');
    } finally {
      listener.dispose();
    }
  }

  Future<void> _finalOwnership() async {
    final state = await host.diagnostic('collect');
    _check(_rootOnly(state) && _owns(state, host.pageId), '压力结束只剩根宿主与根引擎');
    final owners = (state['controllerRecords'] as List).whereType<Map>().where((c) => c['alive'] == true);
    _check(owners.length == 1 && owners.single['pageId'] == host.pageId, '清理后无存活子 Activity 或 Fragment', {'alive': owners.length});
    if (shared) {
      _check(listEquals(state['sharedEnginePageIds'] as List, [host.pageId]), '共享引擎只关联根页面');
    } else {
      _check(listEquals(state['engineAliveIds'] as List, [host.pageId]), '独立子引擎弱引用已释放');
    }
    _check(_receipts.length == 2 * runIndex && _receipts.values.every((r) => r.length == 1), '无重复或迟到的定向回调');
  }
}
