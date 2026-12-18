import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:sijia_page_router/sijia_page_router.dart';
import 'package:sijia_page_router/page_route_plugin/page_route_plugin.dart';

import '../base/page_router/page_factory.dart';
import '../base/page_router/page_route_observer.dart';
import '../base/page_router/page_router.dart';
import 'route_test_host.dart';
import 'route_test_observer.dart';
import 'route_test_page.dart';

part 'route_test_android.dart';
part 'route_test_mixed.dart';
part 'route_test_ohos.dart';
part 'route_test_shared.dart';
part 'route_test_macos.dart';

class RouteTestCase {
  const RouteTestCase(this.id, this.label, this.native, this.run);
  final String id;
  final String label;
  final bool native;
  final Future<void> Function() run;
}

class _ExpectedResult {
  _ExpectedResult(this.token, this.name, this.count);
  final String token;
  final String name;
  final int count;
  final List<Map<String, dynamic>> received = [];
}

/// 所有按钮与自动运行调用相同场景；成功依据真实事件和原生快照。
class RouteTestController extends ChangeNotifier {
  RouteTestController(RouteTestHost host)
      : host = host,
        _macOSFrameClock = host.isMacOS ? _MacOSFrameClock() : null {
    observer = RouteTestObserver(host, reportAsyncError);
  }

  static const _testFlutterUrl = 'sijia://flutter/test';

  final RouteTestHost host;
  final _MacOSFrameClock? _macOSFrameClock;
  final navigatorKey = GlobalKey<NavigatorState>();
  final Map<String, SJPageRouteRequest> _pendingSharedPages = {};
  late final RouteTestObserver observer;
  final List<Map<String, dynamic>> checks = [];
  final List<Map<String, dynamic>> completedCases = [];
  final List<Map<String, dynamic>> callbacks = [];
  final List<String> asyncErrors = [];
  final List<String> disposedInternalIds = [];
  final Set<String> mountedInternalIds = {};
  final Set<String> readyInternalIds = {};
  final Set<String> _aggregatedFailureKeys = {};
  final Map<String, _ExpectedResult> _expected = {};
  final List<Map<String, dynamic>> lifecycleEvents = [];
  final List<({String name, String pageId})> _basePageEvents = [];
  final Set<String> _androidLifecycleAudited = {};
  final Map<String, List<String>> _androidLifecycleOverrides = {};
  final List<Map<String, dynamic>> _androidStressSamples = [];
  final Map<String, Map> _ohosKnownPages = {};
  final Set<String> _ohosLifecycleAudited = {};
  final List<Map<String, dynamic>> _ohosStressSamples = [];
  int _nextId = 0;
  int _completedRuns = 0;
  int runIndex = 0;
  bool busy = false;
  bool _started = false;
  String currentCase = '';
  String hostLifecycle = 'unknown';
  String status = '请选择测试；原生路由与 Flutter 内部路由使用不同入口。';
  Map<String, dynamic>? lastSnapshot;

  List<RouteTestCase> get cases => [
        if (!_usesSharedEngine && (defaultTargetPlatform == TargetPlatform.iOS || host.isMacOS || host.isAndroid || host.isOhos))
          RouteTestCase('native.page.info', 'getPageInfo 按 ID 和 / 查询', true, _nativePageInfo),
        RouteTestCase(
          'native.mixed.chain',
          'Flutter A → Flutter B → Native C → Flutter D${_usesSharedEngine ? '' : ' → Native E'}',
          true,
          _usesSharedEngine ? () => _sharedFlutterOpen(continueFromNative: true) : _runMixedRouteChain,
        ),
        if (!_usesSharedEngine && (defaultTargetPlatform == TargetPlatform.iOS || host.isMacOS || host.isAndroid))
          RouteTestCase('native.mixed.flutter-end', 'Flutter A → Flutter B → Native C → Flutter D', true,
              () => _runMixedRouteChain(stopAtFlutterD: true)),
        RouteTestCase(
            host.isAndroid
                ? 'native.androidActivity'
                : host.isOhos
                    ? 'native.ohosAbility'
                    : host.isMacOS
                        ? 'native.appkit'
                        : 'native.uikit',
            '${host.nativePageName} push 与连续 onResult',
            true,
            _nativeUIKit),
        if (!_usesSharedEngine) ...[
          RouteTestCase('native.flutter.push', host.isMacOS ? 'Flutter 窗口与三次 onResult' : '独立引擎 Flutter push 与三次 onResult',
              true, () => _nativeFlutter(OpenStyle.push)),
          if (!host.isAndroid && !host.isOhos && !host.isMacOS) ...[
            RouteTestCase('native.flutter.present', '独立引擎 Flutter present', true, () => _nativeFlutter(OpenStyle.present)),
            RouteTestCase('native.flutter.fullscreen', '独立引擎 Flutter 全屏呈现', true, () => _nativeFlutter(OpenStyle.presentFullScreen)),
            RouteTestCase('native.modal.back', '从嵌套弹窗返回首页', true, _backFromModal),
          ],
          RouteTestCase('native.main', '原生首页路由返回根页面', true, _openNativeMain),
          RouteTestCase('native.close.url', 'find / closeForPageURL / 引擎释放', true, _closeByURL),
          RouteTestCase('native.back', host.isMacOS ? '聚焦已打开的窗口' : '多引擎 backToPageURL / 隔离', true, _backToRoot),
          RouteTestCase('native.close.list', 'closeForPageList / 多引擎释放', true, _closeList),
        ],
        if (_usesSharedEngine) ...[
          RouteTestCase('flutter.shared.open', '单引擎 Flutter 内部打开、回调与关闭', true, _sharedFlutterOpen),
          if (defaultTargetPlatform == TargetPlatform.iOS)
            RouteTestCase('flutter.shared.presentation', '单引擎 Flutter present、全屏与弹窗', true, _sharedFlutterPresentation),
        ],
        if (host.isMacOS)
          RouteTestCase('macos.windows', '两个 Flutter 窗口分别导航并关闭', true, _macOSWindows),
        RouteTestCase('flutter.result', 'Navigator push / pop(result)', false, _flutterResult),
        RouteTestCase('flutter.replace', 'Navigator pushReplacement', false, _flutterReplacement),
        RouteTestCase('flutter.remove', 'Navigator removeRoute（移除中间页）', false, _flutterRemove),
        RouteTestCase('flutter.popUntil', 'Navigator popUntil（含重复路由名）', false, _flutterPopUntil),
        if (host.isAndroid) ..._androidCases,
        if (host.isOhos) ..._ohosCases,
      ];

  String token(String prefix) => '$prefix-${host.pageId}-${++_nextId}';
  NavigatorState get navigator => navigatorKey.currentState!;
  int get passed => checks.where((check) => check['passed'] == true).length;
  int get failed => checks.where((check) => check['passed'] == false).length;
  int get interrupted => completedCases.where((value) => value['status'] == 'interrupted').length;

  @override
  void dispose() {
    _macOSFrameClock?.dispose();
    super.dispose();
  }

  void basePageLifecycle(String name, String pageId) {
    _basePageEvents.add((name: name, pageId: pageId));
    host.event('basePage.$name', {'pageId': pageId});
  }

  void lifecycle(String name, {String? pageId}) {
    if ((pageId == null || pageId == host.pageId) && ['create', 'appear', 'disappear', 'destroy'].contains(name)) {
      hostLifecycle = name;
    }
    lifecycleEvents.add({'name': name, 'pageId': pageId ?? host.pageId, 'instanceId': host.instanceId});
    host.event('lifecycle.$name', {'pageId': pageId ?? host.pageId});
  }

  void pushSharedFlutterPage(String pageId, SJPageRouteRequest request) {
    if (pageId.isEmpty || pageId == host.pageId || PageRouteObserver.shared.hasRouteWithPageId(pageId)) {
      return;
    }
    final navigator = navigatorKey.currentState;
    if (navigator == null) {
      _pendingSharedPages[pageId] = request;
      return;
    }
    final url = request.getUrlHead();
    final page = url == _testFlutterUrl || url.startsWith('$_testFlutterUrl/')
        ? RouteTestHome(controller: this, pageId: pageId, pageRouteRequest: request)
        : PageFactory.create(pageId, request);
    final settings = RouteSettings(name: page.normalizedPageName, arguments: {PageRouter.kPageIdKey: pageId});
    if (pageId != SJPageRouter.hostPageId) {
      _localFlutterPageIds.add(pageId);
      final options = request.options;
      final Route<void> route;
      if (!options.hasOpenAnimation) {
        route = PageRouteBuilder<void>(
          settings: settings,
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (context, animation, secondaryAnimation) => page,
        );
      } else if (options.openStyle == OpenStyle.dialog) {
        route = DialogRoute<void>(context: navigator.context, settings: settings, builder: (_) => page);
      } else {
        route = MaterialPageRoute<void>(
          settings: settings,
          fullscreenDialog: options.openStyle != OpenStyle.push,
          builder: (_) => page,
        );
      }
      unawaited(navigator.push<void>(route).whenComplete(() => _localFlutterPageIds.remove(pageId)));
      return;
    }
    unawaited(navigator.push<void>(PageRouteBuilder<void>(
      settings: settings,
      // 原生 VC 负责转场动画。
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (context, animation, secondaryAnimation) => PopScope<void>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            SJPageRouter.close(pageId: pageId, animated: true);
          }
        },
        child: page,
      ),
    )));
  }

  final Set<String> _localFlutterPageIds = {};

  bool isLocalFlutterPage(String pageId) => _localFlutterPageIds.contains(pageId);

  void closeFlutterPage(String pageId, {bool animated = true}) {
    if (isLocalFlutterPage(pageId)) {
      popSharedFlutterPage(pageId);
    } else {
      SJPageRouter.close(pageId: pageId, animated: animated);
    }
  }

  void popSharedFlutterPage(String pageId) {
    _pendingSharedPages.remove(pageId);
    if (pageId.isEmpty || pageId == host.pageId) {
      return;
    }
    for (final route in PageRouteObserver.shared.stack) {
      if (route.isActive && PageRouteObserver.parsePageId(route) == pageId) {
        if (route.isCurrent && isLocalFlutterPage(pageId)) {
          navigator.pop();
        } else {
          navigator.removeRoute(route);
        }
        return;
      }
    }
  }

  void onFirstFrame(RouteTestHome page) {
    host.event('page.firstFrame', {
      'pageId': page.pageId,
      'url': page.pageRouteRequest.url,
      'request': page.pageRouteRequest.toJson(),
      'isolateId': host.isolateId,
    });
    if (page.pageId != host.pageId) {
      return;
    }
    final pending = Map.of(_pendingSharedPages);
    _pendingSharedPages.clear();
    pending.forEach(pushSharedFlutterPage);
    unawaited(host.recordVMService());
    if (!host.nativeRouting) {
      status = '当前平台没有原生宿主，可运行 Flutter 内部路由。';
      if (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android || host.isMacOS || host.isOhos) {
        _check(false, '${host.platform} 示例宿主缺失', {'error': host.bootstrapError ?? 'nativeRouting=false'});
      }
      notifyListeners();
    }
    // 原生 onAppear 先于首帧时，SJPageState 会在首帧补发。
    if (host.autoRun) {
      unawaited(_startWhenVisible());
    }
  }

  Future<void> _startWhenVisible() async {
    if (_started) {
      return;
    }
    _started = true;
    try {
      if (host.startDelayMillis > 0) {
        host.event('suite.startDelay', {'millis': host.startDelayMillis});
        // 仅为采集 PID 和内存基线预留窗口，所有通过仍依赖后续真实条件。
        await Future<void>.delayed(Duration(milliseconds: host.startDelayMillis));
      }
      await waitFor('根页面 onAppear', () => hostLifecycle == 'appear');
      if (host.autoRunCase.isEmpty) {
        await runAll();
      } else {
        await runOne(cases.singleWhere((test) => test.id == host.autoRunCase));
      }
    } catch (error, stack) {
      reportAsyncError(error, stack);
      await _saveReport();
    }
  }

  void reportAsyncError(Object error, StackTrace? stack) {
    final message = '$error';
    asyncErrors.add(message);
    _check(false, '异步错误', {'error': message, 'stack': '$stack'});
  }

  bool _check(bool condition, String name, [Map<String, dynamic> details = const {}]) {
    final check = <String, dynamic>{'runIndex': runIndex, 'case': currentCase, 'name': name, 'passed': condition, ...details};
    checks.add(check);
    host.event('check', check);
    // 生命周期回调可以处于 framework build 的第一帧，延后通知 UI。
    WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());
    return condition;
  }

  void _require(bool condition, String name, [Map<String, dynamic> details = const {}]) {
    if (!_check(condition, name, details)) {
      throw StateError(name);
    }
  }

  /// 轮询只等待可观测条件，超时会留下失败；从不以延时结束作为成功。
  Future<void> waitFor(
    String description,
    FutureOr<bool> Function() condition, {
    Duration timeout = const Duration(seconds: 12),
    bool requiresFrames = false,
  }) async {
    final frameClock = requiresFrames ? _macOSFrameClock : null;
    final frameStart = frameClock?.elapsed;
    final watch = Stopwatch()..start();
    while (true) {
      final elapsed = frameClock == null ? watch.elapsed : frameClock.elapsed - frameStart!;
      if (watch.elapsed - elapsed >= _MacOSFrameClock.maximumPause) {
        throw _MacOSFrameWaitInterrupted(description);
      }
      final remaining = timeout - elapsed;
      if (remaining <= Duration.zero) {
        throw TimeoutException('等待超时：$description', timeout);
      }
      if ((frameClock == null || frameClock.framesEnabled) &&
          await Future<bool>.sync(condition).timeout(remaining, onTimeout: () => throw TimeoutException('等待超时：$description', timeout))) {
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  Future<void> runAll() async {
    if (busy) {
      return;
    }
    runIndex = _completedRuns + 1;
    busy = true;
    host.event('suite.start', {'runIndex': runIndex, 'stressCycles': host.stressCycles});
    notifyListeners();
    var canContinue = true;
    for (final test in cases) {
      if (!canContinue) {
        final skipped = {'id': test.id, 'status': 'skipped', 'reason': '上一场景中断或未能恢复初始页面状态'};
        completedCases.add(skipped);
        host.event('case.skipped', skipped);
        continue;
      }
      if (test.native && !host.nativeRouting) {
        final skipped = {'id': test.id, 'status': 'skipped', 'reason': '当前平台没有原生测试宿主'};
        completedCases.add(skipped);
        host.event('case.skipped', skipped);
        continue;
      }
      canContinue = await _execute(test);
    }
    busy = false;
    currentCase = '';
    _completedRuns++;
    status = '完成 $_completedRuns 轮：$passed 个检查通过，$failed 个失败，$interrupted 个场景中断。';
    await _saveReport();
    notifyListeners();
  }

  Future<void> runOne(RouteTestCase test) async {
    if (busy) {
      return;
    }
    runIndex = _completedRuns + 1;
    busy = true;
    notifyListeners();
    await _execute(test);
    busy = false;
    currentCase = '';
    status = '${test.label} 完成：$passed 个检查通过，$failed 个失败，$interrupted 个场景中断。';
    await _saveReport();
    notifyListeners();
  }

  Future<bool> _execute(RouteTestCase test) async {
    currentCase = test.id;
    status = '正在运行：${test.label}';
    final before = failed;
    final watch = Stopwatch()..start();
    final macOSRoutes = host.isMacOS ? PageRouteObserver.shared.stack.toSet() : null;
    Set<String>? macOSWindows;
    String? interruption;
    var recovered = true;
    host.event('case.start', {'id': test.id});
    notifyListeners();
    try {
      if (test.native && !host.nativeRouting) {
        throw StateError('没有原生测试宿主');
      }
      if (macOSRoutes != null) {
        await _waitForMacOSFrames();
        if (host.nativeRouting) {
          macOSWindows = _pages(await host.snapshot()).map((page) => page['pageId'] as String).toSet();
        }
      }
      await test.run();
    } on _MacOSFrameWaitInterrupted catch (error) {
      interruption = error.toString();
      host.event('case.interrupted', {'id': test.id, 'reason': interruption});
    } catch (error, stack) {
      _check(false, '场景异常', {'error': '$error', 'stack': '$stack'});
    }
    if (macOSRoutes != null && (interruption != null || before != failed)) {
      try {
        await _restoreMacOSTestState(macOSRoutes, macOSWindows, waitForDisposal: interruption == null);
      } on _MacOSFrameWaitInterrupted catch (error) {
        recovered = false;
        host.event('case.cleanupInterrupted', {'id': test.id, 'reason': error.toString()});
      } catch (error, stack) {
        recovered = false;
        _check(false, '恢复场景初始状态', {'error': '$error', 'stack': '$stack'});
      }
    }
    final result = {
      'runIndex': runIndex, 'id': test.id, 'passed': interruption == null && before == failed,
      'elapsedMs': watch.elapsedMilliseconds,
      if (interruption != null) ...{'status': 'interrupted', 'reason': interruption},
    };
    completedCases.add(result);
    host.event('case.end', result);
    return interruption == null && recovered;
  }

  Future<void> _saveReport() async {
    try {
      await observer.flush();
      await host.flush();
      if (host.recordingErrors.isNotEmpty) {
        _check(false, '宿主事件持久化', {'errors': List<String>.of(host.recordingErrors)});
      }
      final List<Map<String, dynamic>> sessionFailures = [];
      if (host.nativeRouting) {
        final value = await snapshot();
        if (value['sessionFailures'] is List) {
          for (final failure in value['sessionFailures'] as List) {
            if (failure is! Map) {
              _check(false, '会话错误记录格式无效', {'actual': '$failure'});
              continue;
            }
            final entry = Map<String, dynamic>.from(failure);
            sessionFailures.add(entry);
            if (entry['engineId'] == host.pageId) {
              continue;
            }
            final key = '${entry['engineId']}:${entry['sequence'] ?? jsonEncode(entry)}';
            if (_aggregatedFailureKeys.add(key)) {
              _check(false, '子引擎检查失败', {'failure': entry});
            }
          }
        } else {
          _check(false, '宿主缺少 sessionFailures，无法汇总子引擎错误');
        }
      }
      await host.finish({
        'engineId': host.pageId,
        'runIndex': runIndex,
        'completedRuns': _completedRuns,
        'stressCyclesPerRun': host.isAndroid || host.isOhos ? host.stressCycles : 0,
        'stressWarmupCyclesPerRun': host.isAndroid || host.isOhos ? 5 : 0,
        'platform': host.platform,
        'nativeRouting': host.nativeRouting,
        'checks': List<Map<String, dynamic>>.of(checks),
        'passed': passed,
        'failed': failed,
        'skipped': completedCases.where((value) => value['status'] == 'skipped').length + interrupted,
        if (host.isMacOS) 'interrupted': interrupted,
        'bootstrapError': host.bootstrapError,
        'cases': List<Map<String, dynamic>>.of(completedCases),
        'callbacks': List<Map<String, dynamic>>.of(callbacks),
        'asyncErrors': List<String>.of(asyncErrors),
        'sessionFailures': sessionFailures,
        'lifecycleEvents': List<Map<String, dynamic>>.of(lifecycleEvents),
        'stressSamples': List<Map<String, dynamic>>.of(host.isOhos ? _ohosStressSamples : _androidStressSamples),
        if (host.isOhos) 'ohosStressSamples': List<Map<String, dynamic>>.of(_ohosStressSamples),
        'notes': ['request.onResult 闭包未由当前插件分发，本示例只验证真实 SJPageState.onResult；Navigator.pop(result) 单独验证。'],
      });
    } catch (error, stack) {
      reportAsyncError(error, stack);
    }
  }

  void receiveResult(SJPageRouteRequest request, String name, Map? info, {required String pageId}) {
    final resultToken = info?['token'];
    final received = <String, dynamic>{
      'name': name,
      'info': info ?? {},
      'fromPageId': request.fromPageId,
      'fromFuncId': request.fromFuncId,
      'receiverId': pageId,
      'receiverLifecycle': hostLifecycle,
      if (host.isOhos) 'pageRouteRequest': request.toJson(),
    };
    callbacks.add(received);
    host.event('page.onResult', received);
    final expected = _expected[resultToken];
    // 手动打开的页也显示结果，但不把未参加测试的回调误记为失败。
    if (expected != null) {
      expected.received.add(received);
      _check(name == expected.name, 'onResult 名称', {'expected': expected.name, 'actual': name});
      _check(request.fromPageId == pageId, 'onResult 接收页面 ID', {'actual': request.fromPageId});
      _check(request.fromFuncId == expected.token, 'onResult 请求隔离 fromFuncId', {'expected': expected.token, 'actual': request.fromFuncId});
      _check(info?['token'] == expected.token && info?['value'] == 42, 'onResult 数据', {'actual': info ?? {}});
      _check(expected.received.length <= expected.count, 'onResult 无额外重复', {'count': expected.received.length, 'expected': expected.count});
    } else if (busy) {
      _check(false, '未知或串线 onResult', received);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());
  }

  List<Map> _pages(Map<String, dynamic> snapshot) => (snapshot['pages'] as List).cast<Map>();
  Set<String> _engines(Map<String, dynamic> snapshot) => (snapshot['engineIds'] as List).cast<String>().toSet();
  Map? _ownPage(Map<String, dynamic> snapshot) {
    for (final page in _pages(snapshot)) {
      if (page['pageId'] == host.pageId) {
        return page;
      }
    }
    return null;
  }

  Future<Map<String, dynamic>> snapshot() async {
    await observer.flush();
    final value = await host.snapshot();
    lastSnapshot = Map<String, dynamic>.of(value);
    if (host.isOhos) {
      for (final page in _pages(value)) {
        _ohosKnownPages[page['pageId'] as String] = page;
      }
    }
    if (host.isAndroid || host.isOhos) {
      // UI 只保留一次紧凑快照；历史事件和引擎记录已由宿主流式保存。
      lastSnapshot = {
        for (final field in [
          'platform',
          'sessionId',
          'pages',
          'topId',
          'engineIds',
          'engineAliveIds',
          'controllerAliveIds',
          'managerPageIds',
          'engineCreated',
          'engineDestroyed',
          'engineActive'
        ])
          if (value.containsKey(field)) field: value[field],
        for (final field in ['dartEvents', 'nativeEvents', 'engineRecords', 'controllerRecords'])
          if (value[field] is List) '${field}Count': (value[field] as List).length,
      };
    }
    return value;
  }

  Future<void> refreshSnapshot() async {
    try {
      await snapshot();
      notifyListeners();
    } catch (error, stack) {
      reportAsyncError(error, stack);
    }
  }

  Future<void> _atRoot() async {
    await waitFor('原生根页面显示且转场结束', () async {
      final value = await snapshot();
      return value['topId'] == host.pageId && value['isTransitioning'] != true;
    });
    await waitFor('根页面生命周期 appear', () => hostLifecycle == 'appear');
  }

  Future<void> _restored(Map<String, dynamic> baseline, {Set<String> removedIds = const {}}) async {
    await waitFor('恢复原生根页面、VC 数量和引擎集合', () async {
      final value = await snapshot();
      return value['topId'] == host.pageId && setEquals(_engines(value), _engines(baseline)) && _pages(value).length == _pages(baseline).length;
    });
    final value = await snapshot();
    _require(setEquals(_engines(value), _engines(baseline)), '关闭后原生引擎集合恢复', {'engineIds': value['engineIds'], 'pages': value['pages']});
    if (host.isAndroid && removedIds.isNotEmpty) {
      for (final field in ['engineAliveIds', 'controllerAliveIds']) {
        if (_usesSharedEngine && field == 'engineAliveIds') continue;
        if (baseline[field] is List) {
          final expected = (baseline[field] as List).toSet();
          await waitFor('Android $field 全部恢复基线', () async {
            final current = (await host.diagnostic('collect'))[field];
            return current is List && setEquals(current.toSet(), expected);
          });
          _check(true, 'Android $field 全部恢复基线', {'expected': expected.toList()});
        }
      }
    }
    if (host.isOhos && removedIds.isNotEmpty) {
      await _ohosCollectReleased(removedIds, baseline: baseline);
    }
    for (final field in ['engineAliveIds', 'controllerAliveIds']) {
      if (_usesSharedEngine && field == 'engineAliveIds') {
        continue;
      }
      if (value[field] is List) {
        await waitFor('$field 释放', () async => !(await snapshot())[field].any((dynamic id) => removedIds.contains(id)));
        _check(true, '$field 不再持有关闭页', {'removedIds': removedIds.toList()});
      }
    }
    if (host.isAndroid) {
      await _androidValidateClosed(removedIds);
    }
    if (host.isOhos) {
      await _ohosValidateClosed(removedIds);
    }
  }

  SJPageRouteRequest _request(String url, String requestToken, {Map<String, dynamic> body = const {}, OpenStyle style = OpenStyle.push}) {
    return SJPageRouteRequest(
      url: url,
      body: {'token': requestToken, ...body},
      fromPageId: host.pageId,
      fromFuncId: requestToken,
    )..options.openStyle = style;
  }

  Future<void> _open(SJPageRouteRequest request) {
    final opening = host.isMacOS ? SJPageRouter.openWindow(request) : SJPageRouter.open(request);
    return opening.timeout(const Duration(seconds: 8));
  }

  Future<void> _nativeUIKit() async {
    await _atRoot();
    for (var index = 0; index < 2; index++) {
      final baseline = await snapshot();
      final id = token('uikit');
      final expected = _ExpectedResult(id, 'native-result', 3);
      _expected[id] = expected;
      await _open(_request('sijia://native/test', id, body: {'autoReturnMillis': 900, 'callbackCount': 3}));
      await waitFor('${host.nativePageName} 页面进入导航栈', () async => _pages(await snapshot()).any((page) => page['kind'] == 'native'));
      final opened = await snapshot();
      _require(setEquals(_engines(opened), _engines(baseline)), '${host.nativePageName} push 不创建 Flutter 引擎');
      final nativeIds = _pages(opened).where((page) => page['kind'] == 'native').map((page) => page['pageId'] as String).toSet();
      await waitFor('${host.nativePageName} 连续 onResult', () => expected.received.length >= expected.count);
      await _restored(baseline, removedIds: nativeIds);
      _require(expected.received.length == 3, '${host.nativePageName} 每次请求连续三次回调且无重复', {'token': id, 'count': expected.received.length});
      _require(listEquals(expected.received.map((value) => (value['info'] as Map)['index']).toList(), [0, 1, 2]), '${host.nativePageName} 回调 index 顺序 0/1/2');
      final lifecycle = host.isMacOS ? 'appear' : 'disappear';
      _require(expected.received.every((value) => value['receiverLifecycle'] == lifecycle),
          '原生回调可到达处于 $lifecycle 的接收页');
    }
  }

  Future<void> _nativeFlutter(OpenStyle style) async {
    await _atRoot();
    final baseline = await snapshot();
    final id = token('engine-${style.name}');
    final expected = _ExpectedResult(id, 'flutter-result', 3);
    _expected[id] = expected;
    final url = 'sijia://flutter/test/$id';
    await _open(_request(url, id, body: {'childAction': 'callbackAndClose', 'childDelayMillis': 650, 'resultCount': 3, 'autoTest': true}, style: style));
    String childId = '';
    await waitFor('跨引擎页面真实出现', () async {
      final value = await snapshot();
      final matching = _pages(value).where((page) => page['url'] == url);
      if (matching.isEmpty) {
        return false;
      }
      childId = matching.first['pageId'] as String;
      return value['topId'] == childId && _engines(value).contains(childId);
    });
    final opened = await snapshot();
    _require(childId != host.pageId && _engines(opened).length == _engines(baseline).length + 1, '跨引擎跳转实际创建一个独立引擎',
        {'engineIds': opened['engineIds'], 'pages': opened['pages']});
    await waitFor('跨引擎连续回调', () => expected.received.length >= expected.count, requiresFrames: true);
    await _restored(baseline, removedIds: {childId});
    _require(expected.received.length == 3, '跨引擎连续三次 onResult 无丢失、无重复', {'token': id, 'actual': expected.received.length});
    _require(listEquals(expected.received.map((value) => (value['info'] as Map)['sequence']).toList(), [1, 2, 3]), '连续回调顺序 1/2/3');
    if (style != OpenStyle.present) {
      final isFullScreenOverlay = defaultTargetPlatform == TargetPlatform.iOS && style == OpenStyle.presentFullScreen;
      final expectedLifecycle = host.isMacOS || isFullScreenOverlay ? 'appear' : 'disappear';
      final receiverLifecycles = expected.received.map((value) => value['receiverLifecycle']).toList();
      _require(
        receiverLifecycles.every((lifecycle) => lifecycle == expectedLifecycle),
        '接收跨引擎回调时父页生命周期为 $expectedLifecycle',
        {'expected': expectedLifecycle, 'actual': receiverLifecycles},
      );
    }
    _require(await SJPageRouter.findForPageURL(pageURL: url) == '', '关闭后 find 返回空');
  }

  Future<({String id, String url})> _holdChild(String prefix, {OpenStyle style = OpenStyle.push}) async {
    final id = token(prefix);
    final url = 'sijia://flutter/test/$id';
    await _open(_request(url, id, body: {'childAction': 'hold', 'autoTest': true}, style: style));
    String childId = '';
    await waitFor('新引擎独立页面', () async {
      final value = await snapshot();
      final matching = _pages(value).where((page) => page['url'] == url);
      if (matching.isEmpty) {
        return false;
      }
      childId = matching.first['pageId'] as String;
      return value['topId'] == childId &&
          value['isTransitioning'] != true &&
          _engines(value).contains(childId) &&
          (matching.first['routes'] as List).isNotEmpty;
    });
    _require(childId != host.pageId, '独立引擎使用独立 pageId', {'childId': childId});
    _require(await SJPageRouter.findForPageURL(pageURL: url) == childId, 'findForPageURL 对应新页面 ID', {'url': url, 'id': childId});
    return (id: childId, url: url);
  }

  Future<void> _nativePageInfo() async {
    await _atRoot();
    final baseline = await snapshot();
    final root = await SJPageRouter.getPageInfo(SJPageRouter.hostPageId ?? '');
    final rootRequest = SJPageRouteRequest.fromJson(root['pageRouteRequest'] as Map?);
    _require(root['pageId'] == host.pageId && rootRequest.url == host.request.url, '按 ID 返回页面信息');
    final child = await _holdChild('page-info');
    try {
      final childInfo = await SJPageRouter.getPageInfo(child.id);
      final childRequest = SJPageRouteRequest.fromJson(childInfo['pageRouteRequest'] as Map?);
      _require(
        childInfo['pageId'] == child.id &&
            childRequest.url == child.url &&
            childRequest.fromPageId == host.pageId &&
            childRequest.body?['childAction'] == 'hold',
        '子页 ID、路由参数及来源页正确',
      );
      final rootInfo = await SJPageRouter.getPageInfo('/');
      _require(rootInfo['pageId'] == host.pageId && rootInfo['pageRouteRequest'] is Map, '/ 返回被覆盖的根页面');
      _require((await SJPageRouter.getPageInfo(token('missing'))).isEmpty, '不存在的页面返回空 Map');
    } finally {
      SJPageRouter.closeForPageURL(pageURL: child.url, animated: false);
      await _restored(baseline, removedIds: {child.id});
    }
  }

  Future<void> _closeByURL() async {
    await _atRoot();
    final baseline = await snapshot();
    final child = await _holdChild('close');
    _require(_engines(await snapshot()).length == _engines(baseline).length + 1, '原生 Flutter push 新增一个引擎');
    SJPageRouter.closeForPageURL(pageURL: child.url, animated: true);
    await _restored(baseline, removedIds: {child.id});
    _require(await SJPageRouter.findForPageURL(pageURL: child.url) == '', 'closeForPageURL 后页面不存在');
  }

  Future<void> _backToRoot() async {
    await _atRoot();
    final baseline = await snapshot();
    final first = await _holdChild('back-first');
    final second = await _holdChild('back-second');
    _require(_engines(await snapshot()).length == _engines(baseline).length + 2, '两个请求保留两个独立引擎');
    SJPageRouter.backToPageURL(pageURL: host.request.url, animated: true);
    if (host.isMacOS) {
      await _atRoot();
      _require(_engines(await snapshot()).containsAll({first.id, second.id}), '返回首页只聚焦窗口');
      SJPageRouter.closeForPageList(pageList: [first.url, second.url]);
    }
    await _restored(baseline, removedIds: {first.id, second.id});
    _require(await SJPageRouter.findForPageURL(pageURL: first.url) == '' && await SJPageRouter.findForPageURL(pageURL: second.url) == '', 'back 后两个目标页面均不可查找');
  }

  Future<void> _backFromModal() async {
    await _atRoot();
    final baseline = await snapshot();
    final first = await _holdChild('modal-dialog', style: OpenStyle.dialog);
    final second = await _holdChild('modal-fullscreen', style: OpenStyle.presentFullScreen);
    SJPageRouter.backToPageURL(pageURL: host.request.url, animated: false);
    await _restored(baseline, removedIds: {first.id, second.id});
    _require(await SJPageRouter.findForPageURL(pageURL: first.url) == '' && await SJPageRouter.findForPageURL(pageURL: second.url) == '', '返回后两层弹窗均不可查找');
  }

  Future<void> _openNativeMain() async {
    await _atRoot();
    final baseline = await snapshot();
    final child = await _holdChild('native-main');
    await _open(_request('sijia://native/main', token('main')));
    if (host.isMacOS) {
      await _atRoot();
      _require(_engines(await snapshot()).contains(child.id), '首页命令只聚焦主窗口');
      SJPageRouter.close(pageId: child.id, animated: false);
    }
    await _restored(baseline, removedIds: {child.id});
    _require(await SJPageRouter.findForPageURL(pageURL: child.url) == '', '返回首页后子页不可查找');
  }

  Future<void> _closeList() async {
    await _atRoot();
    final baseline = await snapshot();
    final first = await _holdChild('list-first');
    final second = await _holdChild('list-second');
    SJPageRouter.closeForPageList(pageList: [first.url, second.url], animated: false);
    await _restored(baseline, removedIds: {first.id, second.id});
  }

  MaterialPageRoute<Map<String, dynamic>> internalRoute(String name) {
    final pageId = token('internal');
    return MaterialPageRoute<Map<String, dynamic>>(
      settings: RouteSettings(name: name, arguments: {PageRouter.kPageIdKey: pageId}),
      builder: (_) => RouteTestInternalPage(
        controller: this,
        pageId: pageId,
        routeName: name,
        pageRouteRequest: SJPageRouteRequest(url: 'sijia://flutter$name'),
      ),
    );
  }

  Future<void> _routeSettled(TransitionRoute<dynamic> route) async {
    final pageId = (route.settings.arguments as Map)[PageRouter.kPageIdKey];
    await waitFor('当前 Flutter route 页面完成首帧: $pageId', () => mountedInternalIds.contains(pageId) && readyInternalIds.contains(pageId),
        requiresFrames: true);
    await waitFor('Flutter route 为当前页且动画完成', () => route.isCurrent && route.animation?.status == AnimationStatus.completed,
        requiresFrames: true);
    await observer.flush();
  }

  Future<void> _routeDisposed(Route<dynamic> route) async {
    final pageId = (route.settings.arguments as Map)[PageRouter.kPageIdKey];
    await waitFor(
        '当前内部页面 dispose: $pageId', () => disposedInternalIds.contains(pageId) && !mountedInternalIds.contains(pageId) && !readyInternalIds.contains(pageId),
        requiresFrames: true);
    _check(true, '内部页面实际 dispose', {'pageId': pageId, 'route': route.settings.name});
  }

  Future<void> _sameEngine(Map<String, dynamic>? baseline, List<String> expected) async {
    await observer.flush();
    _require(listEquals(observer.names, expected), 'Dart Navigator 路由表', {'expected': expected, 'actual': observer.names});
    if (baseline != null) {
      final value = await snapshot();
      _require(setEquals(_engines(value), _engines(baseline)), 'Flutter 内部路由保持同一引擎');
      _require(_pages(value).length == _pages(baseline).length && value['topId'] == baseline['topId'], 'Flutter 内部路由不增加原生 VC');
      _require(listEquals((_ownPage(value)?['routes'] as List?)?.cast<String>(), observer.names), '原生 flutterRouteList 与 Dart observer 一致',
          {'native': _ownPage(value)?['routes'], 'dart': observer.names});
    }
  }

  Future<Map<String, dynamic>?> _internalBaseline() async {
    _require(observer.length == 1, '内部场景从 Navigator 根路由开始', {'routes': observer.names});
    if (host.nativeRouting) {
      await _atRoot();
      return snapshot();
    }
    return null;
  }

  Future<void> _flutterResult() async {
    final baseline = await _internalBaseline();
    final initial = observer.names;
    final beforeCallbacks = callbacks.length;
    final beforeBasePageEvents = _basePageEvents.length;
    final route = internalRoute('/internal/result');
    final result = navigator.push<Map<String, dynamic>>(route);
    await _routeSettled(route);
    if (host.isAndroid || host.isOhos) {
      navigator.didStartUserGesture();
      navigator.didStopUserGesture();
    }
    await _sameEngine(baseline, [...initial, '/internal/result']);
    navigator.pop({'source': 'Navigator.pop', 'value': 42});
    final received = await result.timeout(const Duration(seconds: 8));
    _require(received?['value'] == 42 && received?['source'] == 'Navigator.pop', 'Navigator.pop(result) 独立返回通道', {'actual': received ?? {}});
    await _routeDisposed(route);
    await _sameEngine(baseline, initial);
    _require(callbacks.length == beforeCallbacks, 'Navigator.pop(result) 不冒充 SJPageState.onResult');

    final childId = (route.settings.arguments as Map)[PageRouter.kPageIdKey] as String;
    final expectedBasePageEvents = [
      (name: 'didPushNext', pageId: host.pageId),
      (name: 'didPush', pageId: childId),
      (name: 'didPopNext', pageId: host.pageId),
      (name: 'didPop', pageId: childId),
    ];
    final actualBasePageEvents = _basePageEvents.skip(beforeBasePageEvents).toList();
    _require(
      listEquals(actualBasePageEvents, expectedBasePageEvents),
      'BasePage 四个路由回调的页面及顺序',
      {
        'expected': expectedBasePageEvents.map((event) => event.toString()).toList(),
        'actual': actualBasePageEvents.map((event) => event.toString()).toList(),
      },
    );
  }

  Future<void> _flutterReplacement() async {
    final baseline = await _internalBaseline();
    final initial = observer.names;
    final first = internalRoute('/internal/old');
    final result = navigator.push<Map<String, dynamic>>(first);
    await _routeSettled(first);
    final replacement = internalRoute('/internal/replacement');
    final nextResult = navigator.pushReplacement<Map<String, dynamic>, Map<String, dynamic>>(replacement, result: {'replaced': true});
    await _routeSettled(replacement);
    _require((await result.timeout(const Duration(seconds: 8)))?['replaced'] == true, '被替换页 Future 收到 replacement result');
    await _routeDisposed(first);
    await _sameEngine(baseline, [...initial, '/internal/replacement']);
    navigator.pop();
    await nextResult.timeout(const Duration(seconds: 8));
    await _routeDisposed(replacement);
    await _sameEngine(baseline, initial);
  }

  Future<void> _flutterRemove() async {
    final baseline = await _internalBaseline();
    final initial = observer.names;
    final middle = internalRoute('/internal/middle');
    final middleResult = navigator.push<Map<String, dynamic>>(middle);
    await _routeSettled(middle);
    final top = internalRoute('/internal/top');
    final topResult = navigator.push<Map<String, dynamic>>(top);
    await _routeSettled(top);
    navigator.removeRoute(middle);
    await middleResult.timeout(const Duration(seconds: 8));
    await _routeDisposed(middle);
    await _sameEngine(baseline, [...initial, '/internal/top']);
    navigator.pop();
    await topResult.timeout(const Duration(seconds: 8));
    await _routeDisposed(top);
    await _sameEngine(baseline, initial);
  }

  Future<void> _flutterPopUntil() async {
    final baseline = await _internalBaseline();
    final initial = observer.names;
    final first = internalRoute('/internal/duplicate');
    final firstResult = navigator.push<Map<String, dynamic>>(first);
    await _routeSettled(first);
    final middle = internalRoute('/internal/middle');
    final middleResult = navigator.push<Map<String, dynamic>>(middle);
    await _routeSettled(middle);
    final duplicate = internalRoute('/internal/duplicate');
    final duplicateResult = navigator.push<Map<String, dynamic>>(duplicate);
    await _routeSettled(duplicate);
    // 直接移除第一份重名路由，保留顶部同名项，检验原生按前序匹配的行为。
    navigator.removeRoute(first);
    await firstResult.timeout(const Duration(seconds: 8));
    await _routeDisposed(first);
    await _sameEngine(baseline, [...initial, '/internal/middle', '/internal/duplicate']);
    navigator.popUntil((route) => route.isFirst);
    await Future.wait([middleResult, duplicateResult]).timeout(const Duration(seconds: 8));
    await _routeDisposed(middle);
    await _routeDisposed(duplicate);
    await _sameEngine(baseline, initial);
  }

  Future<void> openManualInternal() async {
    final route = internalRoute('/internal/manual-${++_nextId}');
    final value = await navigator.push<Map<String, dynamic>>(route);
    host.event('navigator.manualResult', {'result': value});
    status = 'Navigator.pop 返回：$value';
    notifyListeners();
  }

  Future<void> openManualPage({required String fromPageId, bool native = false, bool newWindow = false, OpenStyle style = OpenStyle.push}) async {
    try {
      final id = token('manual');
      final request = _request(native ? 'sijia://native/test' : _testFlutterUrl, id, style: style)..fromPageId = fromPageId;
      if (newWindow) {
        await SJPageRouter.openWindow(request);
      } else {
        await SJPageRouter.open(request);
      }
    } catch (error, stack) {
      reportAsyncError(error, stack);
    }
  }

  /// 只由原生请求显式携带的 childAction 触发，普通手动页面不会自行关闭。
  Future<void> runChildAction(RouteTestHome page) async {
    final action = page.pageRouteRequest.body?['childAction'];
    if (action == 'macOSWindowNavigator') {
      await _macOSChildNavigator(page);
      return;
    }
    if (action == 'mixedRoute') {
      await _openNextMixedRoute(page);
      return;
    }
    if (action != 'callbackAndClose' && action != 'callback') {
      return;
    }
    try {
      final delayMillis = page.pageRouteRequest.body?['childDelayMillis'];
      if (delayMillis is int && delayMillis > 0) {
        // 留出父引擎采集真实页面 / 引擎快照的窗口；该延时从不作为成功依据。
        await Future<void>.delayed(Duration(milliseconds: delayMillis));
      }
      await sendChildResults(page);
      if (action == 'callbackAndClose') {
        await host.flush();
        host.event('child.close', {'pageId': page.pageId});
        await host.flush();
        SJPageRouter.close(pageId: page.pageId, animated: true);
      }
    } catch (error, stack) {
      reportAsyncError(error, stack);
      await host.flush();
    }
  }

  Future<void> sendChildResults(RouteTestHome page) async {
    final request = page.pageRouteRequest;
    final requestToken = request.body?['token'];
    final resultCount = request.body?['resultCount'];
    final count = resultCount is int ? resultCount : 1;
    for (var index = 1; index <= count; index++) {
      await SJPageRouter.sendPageRouteRespond(
        pageRouteRequest: request,
        name: 'flutter-result',
        info: {'token': requestToken, 'value': 42, 'sequence': index, 'childEngineId': page.pageId, 'childInstanceId': host.instanceId},
      ).timeout(const Duration(seconds: 8));
      host.event('child.callback.sent', {'pageId': page.pageId, 'token': requestToken, 'sequence': index});
    }
  }
}
