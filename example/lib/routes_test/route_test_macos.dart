part of 'route_test_controller.dart';

class _MacOSFrameWaitInterrupted implements Exception {
  const _MacOSFrameWaitInterrupted(this.description);

  final String description;

  @override
  String toString() => 'macOS 桌面绘帧暂停累计超过 ${_MacOSFrameClock.maximumPause.inSeconds} 秒（$description）';
}

class _MacOSFrameClock with WidgetsBindingObserver {
  _MacOSFrameClock() {
    WidgetsBinding.instance.addObserver(this);
    _update();
  }

  static const maximumPause = Duration(seconds: 30);
  final Stopwatch _clock = Stopwatch();

  bool get framesEnabled => WidgetsBinding.instance.framesEnabled;
  Duration get elapsed => _clock.elapsed;

  void _update() {
    if (framesEnabled) {
      _clock.start();
    } else {
      _clock.stop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _update();

  void dispose() => WidgetsBinding.instance.removeObserver(this);
}

extension _MacOSWindowCases on RouteTestController {
  Future<void> _waitForMacOSFrames() =>
      waitFor('Flutter 引擎恢复绘帧', () => WidgetsBinding.instance.framesEnabled, requiresFrames: true);

  Future<void> _restoreMacOSTestState(Set<Route<dynamic>> existingRoutes, Set<String>? existingWindows,
      {required bool waitForDisposal}) async {
    final routes = PageRouteObserver.shared.stack.where((route) => !existingRoutes.contains(route)).toList();
    final removedIds = routes.map(PageRouteObserver.parsePageId).where((id) => id.isNotEmpty).toSet();
    for (final route in routes.reversed) {
      if (route.isActive) route.navigator?.removeRoute(route);
    }

    if (existingWindows != null) {
      final windows = _pages(await host.snapshot()).map((page) => page['pageId'] as String).toList();
      final newWindows = windows.where((id) => !existingWindows.contains(id)).toList();
      for (final id in newWindows.reversed) {
        SJPageRouter.close(pageId: id, animated: false);
      }
      if (newWindows.isNotEmpty) {
        await waitFor('回收场景打开的 macOS 窗口和引擎', () async {
          final state = await host.snapshot();
          final pages = _pages(state);
          final engines = _engines(state);
          return newWindows.every((id) => !engines.contains(id) && pages.every((page) => page['pageId'] != id));
        });
      }
    }

    await observer.flush();
    if (waitForDisposal && removedIds.isNotEmpty) {
      await waitFor('清理场景留下的 Flutter 页面', () {
        final mounted = SJPageStack.stack();
        return removedIds.every((id) => !mountedInternalIds.contains(id) && mounted.every((page) => page.pageId != id));
      }, requiresFrames: true);
    }
  }

  Future<void> _macOSWindows() async {
    await _atRoot();
    _require((await host.diagnostic('showWindow', {'pageId': host.pageId}))['shown'] == true, '首页窗口已置前');
    await _waitForMacOSFrames();
    final baseline = await snapshot();
    final id = token('mac-window');
    final url = 'sijia://flutter/test/$id';
    final result = _ExpectedResult(id, 'flutter-result', 1);
    _expected[id] = result;
    final removedIds = <String>{};
    final sourceURL = 'sijia://flutter/test/$id/source';
    Route<dynamic>? sourceRoute;
    Route<dynamic>? localRoute;

    try {
      await SJPageRouter.open(_request(sourceURL, '$id-source')..options.hasOpenAnimation = false);
      sourceRoute = PageRouteObserver.shared.stack.last;
      final sourceId = PageRouteObserver.parsePageId(sourceRoute);
      await waitFor('主窗口的 Flutter 来源页已挂载', () => SJPageStack.top()?.pageRouteRequest.url == sourceURL, requiresFrames: true);
      await waitFor('主窗口已登记 Flutter 来源页', () async {
        return (await SJPageRouter.getHostPageInfo(sourceId))['pageId'] == host.pageId;
      });
      await SJPageRouter.openWindow(
        _request(url, id, body: {'childAction': 'macOSWindowNavigator', 'autoTest': true})..fromPageId = sourceId,
      );
      await waitFor('第二个 Flutter 窗口已独立完成 Navigator 跳转', () => result.received.isNotEmpty, requiresFrames: true);
      final response = result.received.single;
      _require(response['receiverId'] == sourceId, '窗口回调回到主窗口的 Flutter 内部来源页');
      final data = response['info'] as Map;
      final childId = data['childEngineId'] as String;
      removedIds.add(childId);
      final opened = await snapshot();
      final flutter = _pages(opened).where((page) => page['kind'] == 'flutter').toList();
      _require(flutter.length == 2 && opened['engineInstanceCount'] == 2 &&
          flutter.every((page) => page['windowVisible'] == true && page['engineBound'] == true) &&
          flutter.map((page) => page['windowNumber']).toSet().length == 2,
          '两个可见窗口各绑定自己的 FlutterEngine');
      if (kDebugMode) {
        _require(host.isolateId != null && data['isolateId'] != null && data['isolateId'] != host.isolateId,
            '两个窗口使用不同的 Dart isolate', {'root': host.isolateId, 'child': data['isolateId']});
      }

      final localURL = 'sijia://flutter/test/$id/local';
      await SJPageRouter.open(_request(localURL, '$id-local')..options.hasOpenAnimation = false);
      localRoute = PageRouteObserver.shared.stack.last;
      final currentPageId = PageRouteObserver.parsePageId(localRoute);
      await waitFor('首页窗口仍能通过自己的 Navigator 渲染新页面', () {
        return SJPageStack.top()?.pageRouteRequest.url == localURL;
      }, requiresFrames: true);
      await waitFor('本窗口的原生宿主能查询到内部路由', () async {
        return (await SJPageRouter.getHostPageInfo(currentPageId))['pageId'] == host.pageId;
      });
      final bothOpen = await snapshot();
      _require(_pages(bothOpen).length == _pages(opened).length &&
          setEquals(_engines(bothOpen), _engines(opened)),
          '窗口内跳转维持原有窗口和引擎数量');
      SJPageRouter.close(pageId: currentPageId);
      await waitFor('窗口内页面退出 Navigator', () => SJPageStack.top()?.pageId == sourceId, requiresFrames: true);
      _require((await host.diagnostic('closeWindow', {'pageId': childId}))['closed'] == true,
          'AppKit 关闭指定 Flutter 窗口');
    } finally {
      if (localRoute != null && localRoute.isActive) navigator.removeRoute(localRoute);
      if (sourceRoute != null && sourceRoute.isActive) navigator.removeRoute(sourceRoute);
      SJPageRouter.closeForPageURL(pageURL: url, animated: false);
    }
    await _restored(baseline, removedIds: removedIds);
    await waitFor('主窗口 Navigator 回到根页', () {
      return PageRouteObserver.shared.stack.length == 1 &&
          PageRouteObserver.parsePageId(PageRouteObserver.shared.stack.single) == host.pageId;
    });
  }

  Future<void> _macOSChildNavigator(RouteTestHome page) async {
    final route = internalRoute('/internal/child-window');
    final completion = navigator.push(route);
    try {
      await _routeSettled(route);
      final windowRoot = await SJPageRouter.getPageInfo('/');
      if (windowRoot['pageId'] != host.pageId) {
        throw StateError('Flutter 窗口的 / 应返回当前宿主页');
      }
      await SJPageRouter.sendPageRouteRespond(
        pageRouteRequest: page.pageRouteRequest,
        name: 'flutter-result',
        info: {
          'token': page.pageRouteRequest.body?['token'],
          'value': 42,
          'childEngineId': page.pageId,
          'isolateId': host.isolateId,
        },
      );
    } on _MacOSFrameWaitInterrupted catch (error) {
      host.event('case.interrupted', {'reason': error.toString()});
    } catch (error, stack) {
      reportAsyncError(error, stack);
    } finally {
      if (route.isActive) navigator.removeRoute(route);
      await completion;
    }
  }
}
