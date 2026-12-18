import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sijia_base_kit/sijia_base_kit.dart' show SJBaseKit;
import 'package:sijia_page_router/sijia_page_router.dart';
import 'package:sijia_page_router_example/base/page_router/page_route_observer.dart';
import 'package:sijia_page_router_example/main.dart' show RouteTestApp;
import 'package:sijia_page_router_example/routes_test/route_test_controller.dart';
import 'package:sijia_page_router_example/routes_test/route_test_host.dart';

// Device target: SJ_ROUTER_AUTORUN=1. iOS uses SJ_ROUTER_ENGINE_MODE;
// macOS uses SJ_ROUTER_TEST_SCOPE=single or multi, not a global engine flag.
void main(List<String> args) {
  if (Platform.environment['FLUTTER_TEST'] == 'true') return;
  _AppleSuite? current;
  runZonedGuarded(() async {
    final binding = WidgetsFlutterBinding.ensureInitialized();
    final host = await RouteTestHost.bootstrap(args);
    SJPageRouter.useSharedEngine = Platform.isIOS && binding.platformDispatcher.defaultRouteName == '/';
    SJPageRouter.hostPageId = host.pageId;
    SJPageRouter.hostPageRouteRequest = host.request;
    final suite = _AppleSuite(host);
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
      return {'accepted': true, 'runIndex': suite.runIndex, 'passed': suite.passed, 'failed': suite.failed, 'interrupted': suite.interrupted};
    });
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      suite.reportAsyncError(details.exception, details.stack);
    };
    runApp(RouteTestApp(controller: suite));
  }, (error, stack) {
    debugPrintSynchronously('[AppleRouterError] $error\n$stack');
    current?.reportAsyncError(error, stack);
  });
}

class _AppleSuite extends RouteTestController {
  _AppleSuite(super.host);

  bool get single => host.isMacOS ? Platform.environment['SJ_ROUTER_TEST_SCOPE'] == 'single' : SJPageRouter.useSharedEngine;
  static const _cycles = 30;
  final _receipts = <String, List<String>>{};

  @override
  List<RouteTestCase> get cases => [
        RouteTestCase('apple.root', '根页面与引擎归属', true, _root),
        RouteTestCase('apple.lifecycle', '隐藏与恢复', true, _lifecycle),
        RouteTestCase('apple.sameName', '同名页面定向回调与移除', true, _sameName),
        for (final test in super.cases)
          if (!host.isMacOS || !single || !test.native) test,
        RouteTestCase('apple.pressure', '$_cycles 次打开、关闭和资源释放', true, _pressure),
        RouteTestCase('apple.cleanup', '最终引擎与窗口归属', true, _cleanup),
      ];

  void _check(bool ok, String name, [Map<String, dynamic> details = const {}]) {
    final row = {'case': currentCase, 'runIndex': runIndex, 'name': name, 'passed': ok, ...details};
    checks.add(row);
    host.event('check', row);
  }

  bool _onlyRoot(Map state) =>
      state['topId'] == host.pageId &&
      state['isTransitioning'] == false &&
      (state['pages'] as List).length == 1 &&
      state['engineInstanceCount'] == 1 &&
      listEquals(state['engineIds'] as List, [host.pageId]);

  bool _released(Map state) =>
      _onlyRoot(state) &&
      listEquals(state['controllerAliveIds'] as List, [host.pageId]) &&
      (SJPageRouter.useSharedEngine || listEquals(state['engineAliveIds'] as List, [host.pageId]));

  Future<void> _root() async {
    await waitFor('Root host', () async => _onlyRoot(await snapshot()));
    final state = await snapshot();
    _check(_onlyRoot(state) && host.isolateId != null, '根引擎已绑定', {
      'platform': host.platform,
      'single': single,
      'root': host.pageId,
      'isolate': host.isolateId,
    });
    if (!host.isMacOS) {
      final nativeShared = (state['sharedEnginePageIds'] as List).contains(host.pageId);
      _check(nativeShared == single, 'Dart 路由模式和原生共享引擎登记一致', {'nativeShared': nativeShared, 'dartShared': single, 'sharedIds': state['sharedEnginePageIds']});
    } else {
      _check(['single', 'multi'].contains(Platform.environment['SJ_ROUTER_TEST_SCOPE']), '显式选择同窗口或独立窗口');
    }
  }

  Future<void> _lifecycle() async {
    final events = <String>[];
    final listener = AppLifecycleListener(onStateChange: (state) => events.add(state.name));
    try {
      host.event('apple.background.request', {'single': single});
      await host.flush();
      await waitFor('Real background then resume', () {
        final hidden = events.indexOf('hidden');
        return hidden >= 0 && events.skip(hidden + 1).contains('resumed');
      }, timeout: const Duration(seconds: 45));
      _check(host.isMacOS || events.contains('paused'), '应用实际隐藏并恢复', {'states': events});
      await waitFor('Root visible after resume', () async => _onlyRoot(await snapshot()) && hostLifecycle == 'appear');
      _check((await SJPageRouter.getPageInfo(host.pageId))['pageId'] == host.pageId, '恢复后路由查询仍指向原宿主');
    } finally {
      listener.dispose();
    }
  }

  @override
  void receiveResult(SJPageRouteRequest request, String name, Map? info, {required String pageId}) {
    final receivers = _receipts[request.fromFuncId];
    if (receivers == null) {
      super.receiveResult(request, name, info, pageId: pageId);
      return;
    }
    receivers.add(pageId);
    _check(receivers.length == 1 && name == 'target' && pageId == request.fromPageId && info?['key'] == request.fromFuncId, '回调只到达指定接收页',
        {'pageId': pageId, 'key': request.fromFuncId});
  }

  Future<void> _sameName() async {
    const name = '/internal/apple-duplicate';
    final routes = [internalRoute(name), internalRoute(name)];
    final ids = routes.map(PageRouteObserver.parsePageId).toList();
    final baseline = [...observer.names];
    final results = <Future<Map<String, dynamic>?>>[];
    try {
      for (var i = 0; i < routes.length; i++) {
        final route = routes[i];
        results.add(navigator.push(route));
        await waitFor('Internal frame', () => readyInternalIds.contains(ids[i]) && route.isCurrent && route.animation?.status == AnimationStatus.completed,
            requiresFrames: true);
      }
      await observer.flush();
      _check(ids.toSet().length == 2 && ids.every((id) => id.isNotEmpty) && listEquals(observer.names, [...baseline, name, name]), '同名路由具有不同页面 ID');
      for (final id in ids.reversed) {
        final key = token('direct');
        _receipts[key] = [];
        await SJPageRouter.sendPageRouteRespond(
            pageRouteRequest: SJPageRouteRequest(url: 'sijia://flutter/test', fromPageId: id, fromFuncId: key), name: 'target', info: {'key': key});
        _check(listEquals(_receipts[key], [id]), '回调令牌不串线', {'receiver': id});
        _check((await SJPageRouter.getHostPageInfo(id))['pageId'] == host.pageId, '同名路由均可按 ID 定位宿主', {'id': id});
      }
      navigator.removeRoute(routes.first, <String, dynamic>{'page': ids.first});
      _check((await results.first.timeout(const Duration(seconds: 5)))?['page'] == ids.first, '移除下层页面的返回值');
      await waitFor('Lower page disposed', () => disposedInternalIds.contains(ids.first), requiresFrames: true);
      final state = await snapshot();
      _check((await SJPageRouter.getHostPageInfo(ids.first)).isEmpty, '下层 ID 解除映射');
      _check(routes.last.isCurrent && (await SJPageRouter.getHostPageInfo(ids.last))['pageId'] == host.pageId, '同名栈顶 ID 保留');
      _check(_onlyRoot(state) && listEquals(((state['pages'] as List).single as Map)['routes'] as List, [...baseline, name]), '原生路由表仅移除指定 ID');
      navigator.pop(<String, dynamic>{'page': ids.last});
      _check((await results.last.timeout(const Duration(seconds: 5)))?['page'] == ids.last, '栈顶返回值独立');
      await waitFor('Upper page disposed', () => disposedInternalIds.contains(ids.last), requiresFrames: true);
      await observer.flush();
      _check((await SJPageRouter.getHostPageInfo(ids.last)).isEmpty && listEquals(observer.names, baseline), '同名页关闭后还原');
    } finally {
      for (final route in routes.reversed) {
        if (route.isActive) navigator.removeRoute(route);
      }
    }
  }

  Future<void> _pressure() async {
    final opened = <String>{};
    for (var i = 0; i < _cycles; i++) {
      final key = token('cycle');
      final url = 'sijia://flutter/test/$key';
      final request = SJPageRouteRequest(url: url, fromFuncId: key, body: {'childAction': 'hold', 'autoTest': true, 'token': key})
        ..options.hasOpenAnimation = false;
      String? id;
      try {
        if (host.isMacOS && !single) {
          await SJPageRouter.openWindow(request);
        } else {
          await SJPageRouter.open(request);
        }
        late Map state;
        await waitFor('Child $i ready', () async {
          state = await snapshot();
          if (single) {
            final top = SJPageStack.top();
            if (top == null || top.pageRouteRequest.url != url) return false;
            id = top.pageId;
            return (await SJPageRouter.getHostPageInfo(id!))['pageId'] == host.pageId;
          }
          final child = (state['pages'] as List).whereType<Map>().where((p) => p['url'] == url).firstOrNull;
          id = child?['pageId'] as String?;
          return child != null &&
              state['topId'] == id &&
              state['isTransitioning'] == false &&
              (child['routes'] as List).isNotEmpty &&
              (!host.isMacOS || child['engineBound'] == true && child['windowVisible'] == true);
        }, requiresFrames: single);
        _check(id != null && id != host.pageId && opened.add(id!) && request.fromPageId == host.pageId, '页面 ID 和来源独立', {'cycle': i, 'id': id});
        _check(single ? _onlyRoot(state) : state['engineInstanceCount'] == 2 && (state['engineIds'] as List).toSet().containsAll([host.pageId, id]), '实际引擎实例数量',
            {'cycle': i, 'instances': state['engineInstanceCount']});
      } finally {
        if (!single) {
          SJPageRouter.closeForPageURL(pageURL: url, animated: false);
        } else if (id != null) {
          if (host.isMacOS) {
            SJPageRouter.close(pageId: id, animated: false);
          } else {
            closeFlutterPage(id!, animated: false);
          }
        }
      }
      await waitFor('Cycle $i root and weak references', () async {
        if (navigator.canPop() || SJPageStack.top()?.pageId != host.pageId) return false;
        return _released(await snapshot()) && (await SJPageRouter.getHostPageInfo(id!)).isEmpty;
      }, requiresFrames: single);
      _check(!isLocalFlutterPage(id!) && observer.length == 1, '路由与宿主回收后回到根页', {'cycle': i});
    }
  }

  Future<void> _cleanup() async {
    await waitFor('Final weak references', () async => _released(await snapshot()));
    final state = await snapshot();
    _check(_released(state) && hostLifecycle == 'appear' && !navigator.canPop() && mountedInternalIds.isEmpty, '仅根引擎与根控制器存活',
        {'engines': state['engineIds'], 'controllers': state['controllerAliveIds']});
    if (SJPageRouter.useSharedEngine) {
      _check(state['sharedEngineOwnerId'] == host.pageId && state['sharedEngineDisplayingUI'] == true, '共享引擎恢复根视图渲染');
    }
    _check(_receipts.values.every((list) => list.length == 1), '未收到多余或迟到回调');
  }
}
