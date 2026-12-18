part of 'route_test_controller.dart';

/// Android 诊断只改变真实 Activity / Fragment；结果通过生产 Dart 生命周期独立核验。
extension _AndroidRouteScenarios on RouteTestController {
  List<RouteTestCase> get _androidCases => [
        RouteTestCase('android.internalResult', '内部 Flutter 页面接收 Native / Flutter onResult', true, _androidInternalResult),
        RouteTestCase('android.lifecycle', 'Android 父页面显隐与子页销毁精确交付', true, _androidRootLifecycle),
        RouteTestCase('android.recreate.activity', 'FlutterActivity 真实 recreate / onResult 恢复', true, () => _androidRecreate('activity')),
        RouteTestCase('android.recreate.fragment', 'FlutterFragmentActivity 真实 recreate / onResult 恢复', true, () => _androidRecreate('fragment')),
        RouteTestCase('android.savedState.fragment', '仅 Fragment.SavedState 恢复 ID / 参数 / onResult', true, _androidSavedFragmentState),
        RouteTestCase('android.nativeFragment', '原生 Fragment 回调与释放', true, _androidNativeFragment),
        RouteTestCase('android.fragment', '真实 Fragment hide/show、detach/attach', true, _androidFragment),
        RouteTestCase('android.stress', '${host.stressCycles} 次原生 / Flutter 混合压力', true, _androidStress),
      ];

  // 这些测试需要走真实 Activity / Fragment，两个模式都通过原生路由通道打开宿主。
  Future<void> _androidOpenHost(SJPageRouteRequest request) => SJPageRoutePlugin.shared.open(request).timeout(const Duration(seconds: 8));

  Future<void> _androidInternalResult() async {
    await _atRoot();
    final baseline = await snapshot();
    final initialRoutes = List<String>.of(observer.names);
    final route = internalRoute('/internal/android-result');
    final routeId = PageRouteObserver.parsePageId(route);
    final completed = navigator.push(route);
    try {
      await _routeSettled(route);
      final id = token('internal-native');
      final expected = _ExpectedResult(id, 'native-result', 1);
      _expected[id] = expected;
      final request = SJPageRouteRequest(url: 'sijia://native/test?case=$id',
          body: {'token': id, 'autoReturnMillis': 900, 'callbackCount': 1}, fromFuncId: id);
      SJPageRouter.open(request);
      _require(request.fromPageId == routeId, 'open 自动使用当前内部 Flutter 页面 ID');
      var nativeIds = <String>{};
      await waitFor('内部 Flutter 页打开真实 Native 页面', () async {
        final state = await snapshot();
        nativeIds = _pages(state).where((page) => page['kind'] == 'native').map((page) => page['pageId'] as String).toSet();
        return nativeIds.contains(state['topId']);
      });
      await waitFor('Native 回调到原来的内部 Flutter 页', () => expected.received.length == 1);
      _require(expected.received.single['receiverId'] == routeId, 'Native onResult 精确交付内部 Flutter 页面');
      await _restored(baseline, removedIds: nativeIds);

      final flutterId = token('internal-flutter');
      final flutterExpected = _ExpectedResult(flutterId, 'flutter-result', 1);
      _expected[flutterId] = flutterExpected;
      await SJPageRoutePlugin.shared.sendPageRouteRespond(
        pageRouteRequest: SJPageRouteRequest(url: RouteTestController._testFlutterUrl, fromPageId: routeId, fromFuncId: flutterId),
        name: 'flutter-result', info: {'token': flutterId, 'value': 42},
      );
      await waitFor('生产插件按内部路由查找回调宿主', () => flutterExpected.received.length == 1);
      _require(flutterExpected.received.single['receiverId'] == routeId, '插件 onResult 精确交付内部 Flutter 页面');
    } finally {
      if (route.isActive) navigator.removeRoute(route);
      await completed;
      await _routeDisposed(route);
    }
    await _sameEngine(baseline, initialRoutes);
  }

  String _androidState(Map event) {
    final raw = '${event['event'] ?? event['name'] ?? ''}'.split('.').last;
    final name = raw.startsWith('on') ? raw.substring(2).toLowerCase() : raw.toLowerCase();
    if (name == 'resume') return 'appear';
    if (name == 'pause') return 'disappear';
    if (name == 'hidden' && event['hidden'] is bool) return event['hidden'] == true ? 'disappear' : 'appear';
    if (name == 'hint' && event['visible'] is bool) return event['visible'] == true ? 'appear' : 'disappear';
    return ['create', 'appear', 'disappear', 'destroy'].contains(name) ? name : '';
  }

  List<Map> _androidEvents(Map<String, dynamic> value, String pageId, {required bool dart}) {
    final field = dart ? 'dartEvents' : 'nativeEvents';
    final events = value[field];
    if (events is! List) {
      throw FormatException('Android snapshot 缺少 $field，不能验证事件交付');
    }
    return events.whereType<Map>().where((event) {
      final id = event['pageId'] ?? event['pageId'] ?? event['engineId'];
      final actualDartLifecycle = !dart || '${event['event']}'.startsWith('lifecycle.');
      final source = '${event['event']}';
      final actualNativePage = dart || source.startsWith('android.activity.') || source.startsWith('android.fragment.');
      return id == pageId && actualDartLifecycle && actualNativePage && _androidState(event).isNotEmpty;
    }).toList();
  }

  List<String> _androidStates(Map<String, dynamic> value, String id, {required bool dart}) {
    final result = <String>[];
    for (final event in _androidEvents(value, id, dart: dart)) {
      final state = _androidState(event);
      // 原生 resume、hidden、hint 是可见性证据；它们可能描述同一可见状态。
      // Dart 实际回调始终逐条保留，因此重复派发不会被这里掩盖。
      if (!dart && ['appear', 'disappear'].contains(state) && result.isNotEmpty && result.last == state) continue;
      result.add(state);
    }
    return result;
  }

  Future<void> _androidWaitState(String id, String state, {int minimumCount = 1}) => waitFor(
        'Dart $id $state 至少 $minimumCount 次',
        () async => _androidStates(await snapshot(), id, dart: true).where((value) => value == state).length >= minimumCount,
      );

  Future<void> _androidValidateClosed(Set<String> ids) async {
    for (final id in ids) {
      if (!_androidLifecycleAudited.add(id)) {
        continue;
      }
      final expected = _androidLifecycleOverrides[id] ?? ['create', 'appear', 'disappear', 'destroy'];
      var value = await snapshot();
      final kind = _androidEvents(value, id, dart: false).firstOrNull?['kind'];
      final native = _androidStates(value, id, dart: false);
      _check(listEquals(native, expected), 'Android 原生实际可见状态与销毁顺序', {'pageId': id, 'expected': expected, 'actual': native});
      if (kind == 'flutter') {
        var delivered = false;
        try {
          await waitFor('关闭页真实 Dart onDestroy: $id', () async {
            value = await snapshot();
            return _androidStates(value, id, dart: true).where((name) => name == 'destroy').length == expected.where((name) => name == 'destroy').length;
          }, timeout: const Duration(seconds: 2));
          delivered = true;
        } on TimeoutException {
          // 必须观察到实际 Dart 回调，不能以原生 onDestroy 或引擎已释放代替。
        }
        final dart = _androidStates(value, id, dart: true);
        _check(delivered && dart.contains('destroy'), 'Android Dart onDestroy 独立交付', {'pageId': id, 'delivered': delivered, 'actual': dart});
        _check(listEquals(dart, expected), 'Android Dart 生命周期准确且不重复', {'pageId': id, 'expected': expected, 'actual': dart});
      } else {
        _check(kind == 'native', '关闭页已由原生生命周期识别类型', {'pageId': id, 'kind': kind});
      }
    }
  }

  Future<({String id, String url, String token})> _androidOpenChild(
      {String hostKind = 'activity', String childAction = 'hold', int resultCount = 1, int? expectedResults, bool darkStatusBar = true}) async {
    final requestToken = token('android-$hostKind');
    final url = 'sijia://flutter/test/$requestToken';
    if (expectedResults != null) {
      _expected[requestToken] = _ExpectedResult(requestToken, 'flutter-result', expectedResults);
    }
    final request = _request(url, requestToken, body: {
      'androidHost': hostKind,
      'childAction': childAction,
      'resultCount': resultCount,
      'childDelayMillis': 450,
      'autoTest': true,
    });
    request.options.darkStatusBar = darkStatusBar;
    await _androidOpenHost(request);
    var id = '';
    await waitFor('Android $hostKind 子页引擎及首帧', () async {
      final value = await snapshot();
      final matching = _pages(value).where((page) => page['url'] == url && _engines(value).contains(page['pageId']));
      if (matching.isEmpty) {
        return false;
      }
      id = matching.first['pageId'] as String;
      return value['topId'] == id &&
          value['isTransitioning'] != true &&
          (!_usesSharedEngine || _sharedFlutterVisible(value, id)) &&
          _androidStates(value, id, dart: true).contains('appear');
    });
    _require(id != host.pageId, 'Android 子页使用独立的宿主页 ID', {'childId': id});
    return (id: id, url: url, token: requestToken);
  }

  Future<void> _androidRootLifecycle() async {
    await _atRoot();
    final baseline = await snapshot();
    final before = List<Map<String, dynamic>>.of(lifecycleEvents);
    final child = await _androidOpenChild();
    await waitFor('真实子页覆盖后父页 disappear', () => hostLifecycle == 'disappear');
    SJPageRouter.closeForPageURL(pageURL: child.url, animated: true);
    await _restored(baseline, removedIds: {child.id});
    await _atRoot();
    final added = lifecycleEvents.skip(before.length).where((event) => event['pageId'] == host.pageId).map((event) => event['name']).where((name) => ['appear', 'disappear'].contains(name)).toList();
    _require(listEquals(added, ['disappear', 'appear']), '父页面一次覆盖只交付一次 disappear / appear', {'actual': added});
    _require(lifecycleEvents.where((event) => event['pageId'] == host.pageId && event['name'] == 'create').length == 1, '父页 onCreate 未因返回而重复');
    _require(!lifecycleEvents.any((event) => event['pageId'] == host.pageId && event['name'] == 'destroy'), '存活父页不收到 onDestroy');
  }

  Future<void> _androidRecreate(String hostKind) async {
    if (_usesSharedEngine) {
      return _androidSharedRestore(hostKind);
    }
    await _atRoot();
    final baseline = await snapshot();
    final child = await _androidOpenChild(hostKind: hostKind, childAction: 'callback', expectedResults: 2);
    final expected = _expected[child.token]!;
    await waitFor('重建前子页 onResult', () => expected.received.length == 1);
    final before = await snapshot();
    final framesBefore =
        (before['dartEvents'] as List).whereType<Map>().where((event) => event['pageId'] == child.id && event['event'] == 'page.firstFrame').length;
    final diagnostic = await host.diagnostic('recreateTop', {'pageId': child.id});
    host.event('android.recreate.requested', diagnostic);
    await waitFor('真实 Activity.recreate 后新 Dart 首帧与 onResult', () async {
      final value = await snapshot();
      final frames =
          (value['dartEvents'] as List).whereType<Map>().where((event) => event['pageId'] == child.id && event['event'] == 'page.firstFrame').toList();
      return frames.length > framesBefore && expected.received.length >= 2 && value['topId'] == child.id;
    });
    _require(expected.received.length == 2, '重建前后每次回调只交付一次');
    final instances = expected.received.map((entry) => (entry['info'] as Map)['childInstanceId']).toSet();
    _require(instances.length == 2, 'Activity 重建使用两个真实引擎 incarnation', {'instances': instances.toList()});
    final restored = await snapshot();
    final frames =
        (restored['dartEvents'] as List).whereType<Map>().where((event) => event['pageId'] == child.id && event['event'] == 'page.firstFrame').toList();
    final request = frames.last['request'] as Map;
    _require(request['url'] == child.url && request['fromPageId'] == host.pageId && request['fromFuncId'] == child.token,
        'Activity 重建保留 URL / 来源 ID / fromFuncId', {'actual': request});
    _androidLifecycleOverrides[child.id] = ['create', 'appear', 'disappear', 'destroy', 'create', 'appear', 'disappear', 'destroy'];
    SJPageRouter.closeForPageURL(pageURL: child.url, animated: true);
    await _restored(baseline, removedIds: {child.id});
  }

  Future<void> _androidSavedFragmentState() async {
    if (_usesSharedEngine) {
      return _androidSharedRestore('fragment', savedStateOnly: true);
    }
    await _atRoot();
    final baseline = await snapshot();
    final child = await _androidOpenChild(hostKind: 'fragment', childAction: 'callback', expectedResults: 2, darkStatusBar: false);
    final expected = _expected[child.token]!;
    await waitFor('保存状态前的子页回调', () => expected.received.length == 1);
    final before = await snapshot();
    final framesBefore =
        (before['dartEvents'] as List).whereType<Map>().where((event) => event['pageId'] == child.id && event['event'] == 'page.firstFrame').toList();
    _require((framesBefore.single['request'] as Map)['options']['darkStatusBar'] == false, 'Android 首次接收保留 darkStatusBar=false');
    final diagnostic = await host.diagnostic('restoreFragmentState', {'pageId': child.id});
    _require(diagnostic['savedStateOnly'] == true && diagnostic['activityRequestSupplied'] == false, '恢复只通过真实 Fragment.SavedState 提供页面数据');
    await waitFor('仅 saved state 恢复后同 ID 新引擎首帧及回调', () async {
      final state = await snapshot();
      final frames = (state['dartEvents'] as List).whereType<Map>().where((event) => event['pageId'] == child.id && event['event'] == 'page.firstFrame');
      return frames.length == 2 && expected.received.length == 2 && state['topId'] == child.id;
    });
    final restored = await snapshot();
    final frames =
        (restored['dartEvents'] as List).whereType<Map>().where((event) => event['pageId'] == child.id && event['event'] == 'page.firstFrame').toList();
    final original = framesBefore.single['request'] as Map;
    final request = frames.last['request'] as Map;
    _require(frames.map((frame) => frame['instanceId']).toSet().length == 2, 'saved state 恢复使用新引擎并保留逻辑 ID');
    _require(request['url'] == child.url && request['fromPageId'] == host.pageId && request['fromFuncId'] == child.token, 'saved state 恢复保留 URL 和回调来源',
        {'actual': request});
    _require(mapEquals(request['body'] as Map, original['body'] as Map) && mapEquals(request['options'] as Map, original['options'] as Map),
        'saved state 恢复保留完整参数及 darkStatusBar=false');
    _require(expected.received.length == 2 && expected.received.map((entry) => (entry['info'] as Map)['childInstanceId']).toSet().length == 2,
        'saved state 恢复前后回调各一次且来源准确');
    // startActivity/finish 可使新旧宿主事件交错；此场景按真实实例分别核对。
    _androidLifecycleAudited.add(child.id);
    SJPageRouter.closeForPageURL(pageURL: child.url, animated: true);
    await _restored(baseline, removedIds: {child.id});
    final closed = await snapshot();
    for (final dart in [false, true]) {
      final events = _androidEvents(closed, child.id, dart: dart);
      final identityKey = dart ? 'instanceId' : 'identity';
      final identities = events.map((event) => event[identityKey]).toSet();
      _require(identities.length == 2, 'saved state 恢复的 ${dart ? 'Dart 引擎' : '原生 Fragment'} 实例数准确');
      for (final identity in identities) {
        final states = <String>[];
        for (final event in events.where((event) => event[identityKey] == identity)) {
          final state = _androidState(event);
          if (!dart && ['appear', 'disappear'].contains(state) && states.isNotEmpty && states.last == state) continue;
          states.add(state);
        }
        _require(listEquals(states, ['create', 'appear', 'disappear', 'destroy']), 'saved state 恢复的 ${dart ? 'Dart 引擎' : '原生 Fragment'} 生命周期完整且无重复',
            {'identity': identity, 'actual': states});
      }
    }
  }

  Future<void> _androidSharedRestore(String hostKind, {bool savedStateOnly = false}) async {
    await _atRoot();
    final baseline = await snapshot();
    final child = await _androidOpenChild(hostKind: hostKind, childAction: 'callback', expectedResults: 1, darkStatusBar: false);
    final expected = _expected[child.token]!;
    await waitFor('共享子页首次回调', () => expected.received.length == 1);
    final dartPage = SJPageStack.getPageState(child.id);
    _require(dartPage != null, '重建前共享 Dart 页面实际存在');
    final before = await snapshot();
    final oldIdentities = (before['controllerRecords'] as List).whereType<Map>()
        .where((record) => record['pageId'] == child.id).map((record) => record['identity']).toSet();
    final diagnostic = await host.diagnostic(savedStateOnly ? 'restoreFragmentState' : 'recreateTop', {'pageId': child.id});
    if (savedStateOnly) {
      _require(diagnostic['savedStateOnly'] == true && diagnostic['activityRequestSupplied'] == false, '共享恢复只通过真实 Fragment.SavedState 提供参数');
    }
    await waitFor('新的原生宿主实例恢复共享引擎渲染', () async {
      final state = await snapshot();
      final recreated = (state['controllerRecords'] as List).whereType<Map>().any((record) =>
          record['pageId'] == child.id && !oldIdentities.contains(record['identity']));
      return recreated && _pages(state).where((page) => page['pageId'] == child.id).length == 1 &&
          _sharedFlutterVisible(state, child.id);
    });
    final restored = await snapshot();
    final request = _pages(restored).singleWhere((page) => page['pageId'] == child.id)['request'] as Map;
    _require(request['url'] == child.url && request['fromPageId'] == host.pageId && request['fromFuncId'] == child.token &&
        (request['options'] as Map)['darkStatusBar'] == false, '共享宿主恢复保留 ID、完整路由和回调来源', {'request': request});
    _require(identical(dartPage, SJPageStack.getPageState(child.id)), '原生宿主重建保留同一个共享 Dart 页面状态');
    _require(restored['engineInstanceCount'] == 1 && expected.received.length == 1, '共享宿主重建不创建引擎或重复发送子页回调');
    _androidLifecycleAudited.add(child.id);
    SJPageRouter.closeForPageURL(pageURL: child.url, animated: true);
    await _restored(baseline, removedIds: {child.id});
    final closed = await snapshot();
    final native = _androidEvents(closed, child.id, dart: false);
    final identities = native.map((event) => event['identity']).toSet();
    _require(identities.length == 2, '确实创建并销毁了两个原生宿主实例');
    for (final identity in identities) {
      final states = native.where((event) => event['identity'] == identity).map(_androidState).toList();
      _require(listEquals(states, ['create', 'appear', 'disappear', 'destroy']), '每个原生宿主生命周期完整且无重复', {'identity': identity, 'actual': states});
    }
    final dartStates = _androidStates(closed, child.id, dart: true);
    _require(listEquals(dartStates, ['create', 'appear', 'disappear', 'appear', 'disappear', 'destroy']),
        '共享 Dart 页面只创建和销毁一次，重建期间正确显隐', {'actual': dartStates});
    _require(SJPageStack.getPageState(child.id) == null, '最终关闭后释放共享 Dart 页面');
  }

  Future<void> _androidNativeFragment() async {
    await _atRoot();
    final baseline = await snapshot();
    final id = token('native-fragment');
    final expected = _ExpectedResult(id, 'native-result', 1);
    _expected[id] = expected;
    final url = 'sijia://native/test?case=$id';
    await _open(_request(url, id, body: {'androidHost': 'nativeFragment', 'autoReturnMillis': 800, 'callbackCount': 1}));
    var removedIds = <String>{};
    await waitFor('原生 Fragment 实际显示', () async {
      final value = await snapshot();
      final matching = _pages(value).where((page) => page['url'] == url).toList();
      removedIds = matching.map((page) => page['pageId'] as String).toSet();
      return matching.any((page) => '${page['className']}'.contains('RouterNativeFragment') && page['pageId'] == value['topId']);
    });
    _require(setEquals(_engines(await snapshot()), _engines(baseline)), '原生 Fragment 不创建 Flutter 引擎');
    await waitFor('原生 Fragment onResult', () => expected.received.isNotEmpty);
    await _restored(baseline, removedIds: removedIds);
    _require(expected.received.length == 1, '原生 Fragment 回调一次且来源参数准确');
  }

  Future<void> _androidFragment() async {
    await _atRoot();
    final baseline = await snapshot();
    final child = await _androidOpenChild(hostKind: 'fragment');
    final initialEngines = _engines(await snapshot());
    await host.diagnostic('fragmentHide', {'pageId': child.id});
    await _androidWaitState(child.id, 'disappear');
    await host.diagnostic('fragmentShow', {'pageId': child.id});
    await _androidWaitState(child.id, 'appear', minimumCount: 2);
    _require(setEquals(_engines(await snapshot()), initialEngines), 'Fragment hide/show 保持引擎集合');
    await host.diagnostic('fragmentDetach', {'pageId': child.id});
    await _androidWaitState(child.id, 'disappear', minimumCount: 2);
    await host.diagnostic('fragmentAttach', {'pageId': child.id});
    await _androidWaitState(child.id, 'appear', minimumCount: 3);
    final after = await snapshot();
    _require(_pages(after).any((page) => page['pageId'] == child.id && page['url'] == child.url), 'Fragment attach 后保留页面 ID 与请求');
    if (_usesSharedEngine) {
      await waitFor('Fragment attach 后重新绑定并显示共享引擎', () async => _sharedFlutterVisible(await snapshot(), child.id));
    }
    _androidLifecycleOverrides[child.id] = ['create', 'appear', 'disappear', 'appear', 'disappear', 'appear', 'disappear', 'destroy'];
    SJPageRouter.closeForPageURL(pageURL: child.url, animated: true);
    await _restored(baseline, removedIds: {child.id});
  }

  Future<void> _androidStressCycle(int cycle, {required bool warmup}) async {
    await _atRoot();
    final baseline = await snapshot();
    final native = cycle.isEven;
    final id = token('${warmup ? 'warmup' : 'stress'}-$cycle');
    final expected = _ExpectedResult(id, native ? 'native-result' : 'flutter-result', 1);
    _expected[id] = expected;
    final url = native ? 'sijia://native/test?case=$id' : 'sijia://flutter/test/$id';
    await _androidOpenHost(_request(url, id,
        body: native
            ? {'autoReturnMillis': 600, 'callbackCount': 1}
            : {'childAction': 'callbackAndClose', 'childDelayMillis': 450, 'resultCount': 1, 'autoTest': true}));
    final kind = native ? 'native' : 'flutter';
    String? visibleChildId;
    // 子页可能在下一次 Dart 轮询前自动关闭，使用宿主保留的真实显示事件。
    await waitFor('压力循环 $cycle 真实子页', () async {
      final value = await snapshot();
      final appeared = (value['nativeEvents'] as List).whereType<Map>().where(
        (event) => event['event'] == 'android.activity.appear' && event['url'] == url && event['kind'] == kind,
      ).firstOrNull;
      visibleChildId = appeared?['pageId'] as String?;
      if (visibleChildId == null) return false;
      return native || (value['dartEvents'] as List).whereType<Map>().any(
        (event) => event['event'] == 'page.firstFrame' && event['pageId'] == visibleChildId && event['url'] == url,
      );
    });
    final childId = visibleChildId!;
    await waitFor('压力循环 $cycle onResult', () => expected.received.isNotEmpty);
    await _restored(baseline, removedIds: {childId});
    _require(expected.received.length == 1, '压力循环 onResult 无丢失 / 无重复', {'cycle': cycle, 'token': id});
    if (!native) {
      _require((expected.received.single['info'] as Map)['childEngineId'] == childId, '压力回调来自实际 Flutter 子页', {'cycle': cycle, 'childId': childId});
    }
  }

  Future<void> _androidStressCheckpoint(String phase, int cycle) async {
    await host.diagnostic('collect');
    final diagnostics = await host.diagnostic('checkpoint', {'label': '$phase-$cycle'});
    final value = await snapshot();
    final sample = <String, dynamic>{
      'runIndex': runIndex,
      'phase': phase,
      'cycle': cycle,
      'engineIds': value['engineIds'],
      'engineAliveIds': value['engineAliveIds'],
      'controllerAliveIds': value['controllerAliveIds'],
      'managerPageIds': value['managerPageIds'],
      'diagnostics': Map<String, dynamic>.of(diagnostics)..remove('snapshot'),
      'isolateId': host.isolateId,
    };
    _androidStressSamples.add(sample);
    host.event('stress.checkpoint', sample);
    await host.flush();
    _require(_engines(value).length == 1 && _engines(value).contains(host.pageId), '压力阶段仅保留根引擎', {'phase': phase, 'cycle': cycle});
    for (final field in ['engineAliveIds', 'controllerAliveIds']) {
      if (_usesSharedEngine && field == 'engineAliveIds') {
        _require(value['engineInstanceCount'] == 1, '共享压力阶段始终只有一个实际引擎');
        continue;
      }
      final alive = value[field];
      _require(alive is List && setEquals(alive.toSet(), {host.pageId}), '压力阶段 $field 仅保留根页面', {'phase': phase, 'cycle': cycle, 'actual': alive});
    }
  }

  Future<void> _androidStress() async {
    await _atRoot();
    await _androidStressCheckpoint('baseline', 0);
    for (var index = 1; index <= 5; index++) {
      await _androidStressCycle(index, warmup: true);
    }
    await _androidStressCheckpoint('warmup', 0);
    for (var cycle = 1; cycle <= host.stressCycles; cycle++) {
      await _androidStressCycle(cycle, warmup: false);
      if (cycle % 10 == 0 || cycle == host.stressCycles) {
        await _androidStressCheckpoint('measured', cycle);
      }
    }
  }
}
