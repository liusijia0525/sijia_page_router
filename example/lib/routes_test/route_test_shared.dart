part of 'route_test_controller.dart';

extension _SharedRouteCases on RouteTestController {
  bool get _usesSharedEngine => (defaultTargetPlatform == TargetPlatform.iOS || host.isAndroid || host.isOhos) && SJPageRouter.useSharedEngine;

  Future<void> _sharedFlutterOpen({bool continueFromNative = false}) async {
    await _atRoot();
    final baseline = await snapshot();
    await _checkRootHostInfo();
    final id = token('shared-open');
    final url = 'sijia://flutter/test/$id';
    final expected = _ExpectedResult(id, 'flutter-result', 1);
    _expected[id] = expected;
    await SJPageRouter.open(_request(url, id));
    SJPageState? child;
    await waitFor('Flutter B 已加入共享 Navigator', () {
      final children = SJPageStack.stack().where((page) => page.pageRouteRequest.url == url);
      child = children.firstOrNull;
      return child != null && navigator.canPop();
    });
    final page = child!;
    try {
      final opened = await snapshot();
      _require(SJPageRouter.hostPageId == host.pageId && opened['topId'] == host.pageId &&
          _pages(opened).length == _pages(baseline).length && setEquals(_engines(opened), _engines(baseline)),
          'Flutter B 复用 A 的原生容器和引擎');
      await SJPageRouter.sendPageRouteRespond(pageRouteRequest: page.pageRouteRequest, name: 'flutter-result',
          info: {'token': id, 'value': 42});
      await waitFor('Flutter B 将回调交给 A', () => expected.received.length == 1);
      _require(expected.received.single['receiverId'] == host.pageId, 'Flutter B 的回调到达 A');

      final nativeURL = 'sijia://native/test?local=$id';
      final flutterURL = 'sijia://flutter/test/$id/D';
      final next = _request(flutterURL, '$id-D')..fromPageId = null;
      await SJPageRouter.open(SJPageRouteRequest(url: nativeURL, body: {
        if (continueFromNative) 'mixedRouteNext': next.toJson(),
      }));
      String? nativeId;
      await waitFor('Flutter B 打开原生 C', () async {
        final state = await snapshot();
        final nativePage = _pages(state).where((item) => item['url'] == nativeURL).firstOrNull;
        nativeId = nativePage?['pageId'] as String?;
        return nativeId != null &&
            (continueFromNative || state['topId'] == nativeId) &&
            (nativePage?['request'] as Map?)?['fromPageId'] == page.pageId;
      });
      _check(true, '原生 C 保留 Dart Flutter B 的来源 ID', {'pageId': nativeId});
      final nativePageId = nativeId!;
      final removedIds = {nativePageId};
      if (continueFromNative) {
        String? flutterId;
        await waitFor('原生 C 打开 Flutter D', () async {
          final state = await snapshot();
          final flutterPage = _pages(state).where((item) => item['url'] == flutterURL && item['pageId'] == state['topId']).firstOrNull;
          flutterId = flutterPage?['pageId'] as String?;
          return flutterId != null && (flutterPage?['request'] as Map?)?['fromPageId'] == nativePageId &&
              _sharedFlutterVisible(state, flutterId!);
        });
        final childId = flutterId!;
        _check(true, '原生 C 发起 Flutter D 并复用共享引擎', {'pageId': childId});
        SJPageRouter.close(pageId: childId, animated: false);
        removedIds.add(childId);
        await waitFor('Flutter D 返回原生 C 并销毁', () async {
          final state = await snapshot();
          if ((host.isAndroid || host.isOhos) && (state['controllerAliveIds'] as List).contains(childId)) {
            await host.diagnostic('collect');
            return false;
          }
          return state['topId'] == nativePageId &&
              !_engines(state).contains(childId) &&
              !(state['controllerAliveIds'] as List).contains(childId) &&
              SJPageStack.stack().every((item) => item.pageId != childId);
        });
        final events = lifecycleEvents.where((event) => event['pageId'] == childId).map((event) => event['name']).toList();
        _require(events.where((event) => event == 'destroy').length == 1 && events.contains('dispose'),
            'Flutter D 收到一次 onDestroy 并 dispose', {'pageId': childId, 'lifecycle': events});
        if (host.isAndroid) {
          _androidLifecycleOverrides[nativePageId] = ['create', 'appear', 'disappear', 'appear', 'disappear', 'destroy'];
        }
      }
      SJPageRouter.close(pageId: nativePageId, animated: false);
      await _restored(baseline, removedIds: removedIds);
      await waitFor('A 恢复共享引擎并显示 Flutter B', () async {
        return _sharedFlutterVisible(await snapshot(), host.pageId) && SJPageStack.top()?.pageId == page.pageId;
      });
      _check(true, '关闭原生 C 后恢复 Flutter B', {'pageId': page.pageId});
    } finally {
      closeFlutterPage(page.pageId, animated: false);
      await waitFor('Flutter B 从 Dart 栈关闭', () => SJPageStack.stack().every((item) => item.pageId != page.pageId));
    }
    final closed = await snapshot();
    _require(navigator.canPop() == false && closed['topId'] == host.pageId && !isLocalFlutterPage(page.pageId),
        '关闭 Flutter B 后回到 A，原生宿主保持有效');
  }

  Future<void> _sharedFlutterPresentation() async {
    await _atRoot();
    final baseline = await snapshot();
    for (final style in [OpenStyle.present, OpenStyle.presentFullScreen, OpenStyle.dialog]) {
      final id = token('shared-${style.name}');
      final url = 'sijia://flutter/test/$id';
      await _open(_request(url, id, style: style));
      SJPageState? child;
      await waitFor('Flutter 弹出页完成挂载', () {
        child = SJPageStack.stack().where((page) => page.pageRouteRequest.url == url).firstOrNull;
        return child != null;
      });
      final page = child!;
      final pageId = page.pageId;
      try {
        _require(page.mounted, 'Flutter 弹出页仍已挂载', {'pageId': pageId});
        final route = page.mounted ? ModalRoute.of(page.context) : null;
        await waitFor('Flutter 弹出页成为当前路由', () => route?.isCurrent == true);
        final isExpectedRoute = style == OpenStyle.dialog
            ? route is DialogRoute
            : route is MaterialPageRoute && route.fullscreenDialog;
        _require(isExpectedRoute, 'Flutter 使用请求的呈现方式', {'style': style.name, 'pageId': pageId});
        final state = await snapshot();
        _require(state['topId'] == host.pageId &&
            _pages(state).length == _pages(baseline).length &&
            setEquals(_engines(state), _engines(baseline)),
            'Flutter 弹出页复用首页的原生宿主', {'style': style.name, 'pageId': pageId});
      } finally {
        closeFlutterPage(pageId);
        await waitFor('Flutter 弹出页关闭', () => SJPageStack.stack().every((page) => page.pageId != pageId));
      }
    }
  }

  bool _sharedFlutterVisible(Map<String, dynamic> state, String pageId) =>
      state['sharedEngineOwnerId'] == pageId && state['sharedEngineDisplayingUI'] == true && SJPageRouter.hostPageId == pageId;

  Future<void> _checkRootHostInfo() async {
    final events = lifecycleEvents.where((event) => event['pageId'] == host.pageId).map((event) => event['name']).toList();
    final createIndex = events.indexOf('create');
    _require(createIndex >= 0 && events.indexOf('appear') > createIndex, 'A 冷启动依次收到 onCreate 和 onAppear', {'lifecycle': events});
    final rootInfo = await SJPageRouter.getHostPageInfo('/');
    if (defaultTargetPlatform == TargetPlatform.iOS || host.isAndroid || host.isOhos) {
      _require(
        rootInfo['pageId'] == host.pageId && (rootInfo['pageRouteRequest'] as Map?)?['url'] == host.request.url,
        '根页别名 / 返回首页宿主',
        {'expectedPageId': host.pageId, 'expectedUrl': host.request.url, 'actual': rootInfo},
      );
    } else {
      _require(rootInfo.isEmpty, '未登记为 Flutter 路由 ID 的原生根页别名返回空结果');
    }
    final unknownPageId = 'missing-${host.pageId}';
    _require((await SJPageRouter.getHostPageInfo(unknownPageId)).isEmpty, '未知 Flutter 路由 ID 返回空结果', {'pageId': unknownPageId});
    await _checkFlutterRouteHost('A', host.pageId, host.request.url);
  }

  Future<void> _checkFlutterRouteHost(String stage, String hostPageId, String hostUrl) async {
    final route = internalRoute('/internal/host-info-$stage');
    final pageId = PageRouteObserver.parsePageId(route);
    final opened = navigator.push(route);
    try {
      await _routeSettled(route);
      _require(pageId.isNotEmpty && pageId != hostPageId, 'Flutter $stage 的内部路由使用独立的 pageId');
      final info = await SJPageRouter.getHostPageInfo(pageId);
      _require(info['pageId'] == hostPageId && (info['pageRouteRequest'] as Map?)?['url'] == hostUrl,
          '按内部 Flutter 路由的 pageId 查询到 $stage 的宿主信息', {'pageId': pageId, 'expectedHost': hostPageId, 'actual': info['pageId']});
    } finally {
      if (route.isActive) navigator.removeRoute(route);
      await opened;
      await _routeDisposed(route);
    }
    await observer.flush();
    _require((await SJPageRouter.getHostPageInfo(pageId)).isEmpty, '内部 Flutter 路由移除后返回空结果', {'pageId': pageId});
  }
}
