part of 'route_test_controller.dart';

/// 鸿蒙系统页面、引擎存活与 Dart 回调分开观测，GC 由外部设备驱动实际触发。
extension _OhosRouteScenarios on RouteTestController {
  List<RouteTestCase> get _ohosCases => [
        if (_usesSharedEngine)
          RouteTestCase('ohos.shared', '共享 Ability / Entry 挂载恢复、宿主查询与非顶页关闭', true, _ohosShared),
        RouteTestCase('ohos.lifecycle', '鸿蒙父子页面生命周期独立核验', true, _ohosRootLifecycle),
        RouteTestCase('ohos.back', '系统返回先弹出 Flutter 内部路由再关闭宿主', true, _ohosBack),
        RouteTestCase('ohos.close.pageId', '指定非顶页 ID 关闭与未知 ID 隔离', true, _ohosCloseById),
        RouteTestCase('ohos.missingTargets', 'batch / back 目标不存在不误关', true, _ohosMissingTargets),
        RouteTestCase('ohos.queryDuplicate', '同 URL 不同 query 查找与关闭', true, _ohosQueryDuplicate),
        RouteTestCase('ohos.options', 'darkStatusBar=false 完整请求与回调往返', true, _ohosOptionsRoundtrip),
        RouteTestCase('ohos.entry', 'Flutter Entry 独立引擎与宿主 Ability 保留', true, _ohosEntry),
        RouteTestCase('ohos.stress', '${host.stressCycles} 次鸿蒙原生 / Flutter / Entry 压力', true, _ohosStress),
      ];

  Future<void> _ohosShared() async {
    _require(SJPageRouter.useSharedEngine, '鸿蒙示例已启用共享引擎');
    await _sharedFlutterOpen(continueFromNative: true);
    await _ohosBack();
    await _ohosCloseById();
    await _atRoot();
    final baseline = await snapshot();
    final entry = await _ohosOpenChild(hostKind: 'entry', childAction: 'callback', expectedResults: 1);
    final opened = await snapshot();
    _require(opened['engineInstanceCount'] == 1 &&
        (opened['sharedEnginePageIds'] as List).contains(entry.id) &&
        opened['sharedEngineOwnerId'] == entry.id, 'Entry 与 Ability 共享一个真实引擎且 Entry 持有渲染视图');
    final route = SJPageStack.stack().lastWhere((page) => page.hostId == entry.id);
    final info = await SJPageRouter.getHostPageInfo(route.pageId);
    _require(info['pageId'] == entry.id, 'Entry 按 Flutter 路由 ID 解析宿主');
    final internal = internalRoute('/internal/ohos-entry-back');
    final popped = navigator.push(internal);
    await _routeSettled(internal);
    await host.diagnostic('back');
    await popped.timeout(const Duration(seconds: 12));
    await _routeDisposed(internal);
    _require((await snapshot())['topId'] == entry.id, 'Entry 内部路由返回后宿主保留');
    await host.diagnostic('back');
    await _restored(baseline, removedIds: {entry.id});
    final restored = await snapshot();
    _require(restored['sharedEngineOwnerId'] == host.pageId && restored['sharedEngineDisplayingUI'] == true &&
        restored['engineInstanceCount'] == 1 && SJPageRouter.hostPageId == host.pageId,
        'Entry 关闭后 Ability 恢复原有引擎、渲染和 Dart 宿主信息');
  }

  Future<void> _ohosBack() async {
    await _atRoot();
    final baseline = await snapshot();
    final route = internalRoute('/internal/ohos-back');
    final popped = navigator.push(route);
    await _routeSettled(route);
    await host.diagnostic('back');
    await popped.timeout(const Duration(seconds: 12));
    await _routeDisposed(route);
    _ohosRequireSamePages(baseline, await snapshot(), '系统返回只弹出 Ability 内部 Flutter 路由');
    final child = await _ohosOpenChild();
    await host.diagnostic('back');
    await _restored(baseline, removedIds: {child.id});
    _check(true, 'Flutter 根路由返回后由系统关闭对应 Ability');
  }

  List<String> _ohosStates(Map<String, dynamic> value, String pageId, {required bool dart}) {
    final events = value[dart ? 'dartEvents' : 'nativeEvents'];
    if (events is! List) throw FormatException('OHOS snapshot 缺少 ${dart ? 'dartEvents' : 'nativeEvents'}');
    final nativePattern = RegExp(r'^ohos\.(flutter|native|entry)\.(create|appear|disappear|destroy)$');
    final result = <String>[];
    for (final event in events.whereType<Map>()) {
      final id = event['pageId'] ?? event['pageId'] ?? event['engineId'];
      final name = '${event['event'] ?? ''}';
      if (id != pageId || (dart ? !name.startsWith('lifecycle.') : !nativePattern.hasMatch(name))) continue;
      final state = name.split('.').last;
      if (['create', 'appear', 'disappear', 'destroy'].contains(state)) result.add(state);
    }
    // 不合并重复事件；ohos.engine.* 不能充当原生页面生命周期证据。
    return result;
  }

  bool _ohosValidLifecycle(List<String> states) {
    if (states.length < 4 || states.first != 'create' || states.last != 'destroy') return false;
    if (states.where((s) => s == 'create').length != 1 || states.where((s) => s == 'destroy').length != 1) return false;
    var visible = false;
    for (final state in states.skip(1).take(states.length - 2)) {
      if (state == 'appear' && !visible) {
        visible = true;
      } else if (state == 'disappear' && visible) {
        visible = false;
      } else {
        return false;
      }
    }
    return !visible;
  }

  Future<void> _ohosValidateClosed(Set<String> ids) async {
    for (final id in ids) {
      if (_ohosLifecycleAudited.contains(id)) continue;
      final kind = _ohosKnownPages[id]?['kind'];
      var value = await snapshot();
      await waitFor('OHOS 原生页面真实 destroy: $id', () async {
        value = await snapshot();
        return _ohosStates(value, id, dart: false).contains('destroy');
      });
      final native = _ohosStates(value, id, dart: false);
      _check(_ohosValidLifecycle(native), 'OHOS 原生页面生命周期完整且不重复', {'pageId': id, 'actual': native});
      if (kind == 'flutter') {
        var delivered = false;
        try {
          await waitFor('OHOS Dart onDestroy 独立交付: $id', () async {
            value = await snapshot();
            return _ohosStates(value, id, dart: true).contains('destroy');
          }, timeout: const Duration(seconds: 4));
          delivered = true;
        } on TimeoutException {
          // 缺失 Dart 回调必须失败，不以原生销毁或引擎数量替代。
        }
        final dart = _ohosStates(value, id, dart: true);
        _check(delivered && dart.where((s) => s == 'destroy').length == 1, 'OHOS Dart onDestroy 实际交付一次', {'pageId': id, 'actual': dart});
        _check(listEquals(dart, native), 'OHOS Dart 与独立原生生命周期逐条一致', {'pageId': id, 'native': native, 'dart': dart});
      } else {
        _check(kind == 'native', 'OHOS 关闭页类型来自真实快照', {'pageId': id, 'kind': kind});
      }
      _ohosLifecycleAudited.add(id);
    }
  }

  Future<void> _ohosCollectReleased(Set<String> ids, {Map<String, dynamic>? baseline}) async {
    // native 只发 GC_REQUEST 并留 700ms 窗口；外部 hidumper 负责实际 GC。
    await host.diagnostic('collect');
    for (final field in ['engineAliveIds', 'controllerAliveIds', 'managerPageIds']) {
      final expected = baseline?[field];
      await waitFor('OHOS 实际 $field 释放', () async {
        final current = (await snapshot())[field];
        if (current is! List) throw FormatException('OHOS snapshot 缺少 $field');
        return !current.any(ids.contains) && (expected is! List || setEquals(current.toSet(), expected.toSet()));
      }, timeout: const Duration(seconds: 20));
      _check(true, 'OHOS 实际 $field 不再持有关闭页', {'removedIds': ids.toList(), if (expected is List) 'expected': expected});
    }
  }

  Object? _ohosCanonical(Object? value) {
    if (value is Map) {
      final keys = value.keys.cast<String>().toList()..sort();
      return {for (final key in keys) key: _ohosCanonical(value[key])};
    }
    if (value is List) return value.map(_ohosCanonical).toList();
    return value;
  }

  bool _ohosSameData(Object? first, Object? second) => jsonEncode(_ohosCanonical(first)) == jsonEncode(_ohosCanonical(second));

  Future<({String id, String url, String token, Map<String, dynamic> request})> _ohosOpenChild(
      {String hostKind = 'ability', String childAction = 'hold', int? expectedResults, String? url, bool richOptions = false}) async {
    final requestToken = token('ohos-$hostKind');
    final target = url ?? 'sijia://flutter/test/$requestToken';
    if (expectedResults != null) _expected[requestToken] = _ExpectedResult(requestToken, 'flutter-result', expectedResults);
    final request = _request(target, requestToken, body: {
      'ohosHost': hostKind,
      'childAction': childAction,
      'resultCount': expectedResults ?? 1,
      'childDelayMillis': 700,
      'autoTest': true,
      if (richOptions)
        'nested': {
          'text': '鸿蒙✅',
          'enabled': false,
          'list': [1, null, 'two']
        },
    });
    if (richOptions) {
      request.options
        ..darkStatusBar = false
        ..pageBgClear = true
        ..pageBgColor = '#112233'
        ..hideStatusBar = true
        ..hideBottomBar = false
        ..hasOpenAnimation = false;
    }
    // These scenarios audit a real Ability/Entry, including in shared mode.
    await SJPageRoutePlugin.shared.open(request);
    var id = '';
    await waitFor('OHOS $hostKind 子页独立引擎及 Dart appear', () async {
      final value = await snapshot();
      final matches = _pages(value).where((page) => page['url'] == target && _engines(value).contains(page['pageId']));
      if (matches.isEmpty) return false;
      id = matches.last['pageId'] as String;
      return value['topId'] == id && _ohosStates(value, id, dart: true).contains('appear');
    });
    _require(id != host.pageId, 'OHOS 子页具有独立 pageId', {'id': id});
    return (id: id, url: target, token: requestToken, request: request.toJson());
  }

  Future<void> _ohosRootLifecycle() async {
    await _atRoot();
    final baseline = await snapshot();
    final before = lifecycleEvents.length;
    final child = await _ohosOpenChild();
    await waitFor('OHOS 覆盖父页 disappear', () => hostLifecycle == 'disappear');
    SJPageRouter.close(pageId: child.id, animated: false);
    await _restored(baseline, removedIds: {child.id});
    await _atRoot();
    final states = lifecycleEvents.skip(before).where((event) => event['pageId'] == host.pageId)
        .map((event) => event['name']).where((name) => name == 'appear' || name == 'disappear').toList();
    _require(listEquals(states, ['disappear', 'appear']), 'OHOS 父页一次覆盖准确交付 disappear / appear', {'actual': states});
    final parent = lifecycleEvents.where((event) => event['pageId'] == host.pageId);
    _require(parent.where((event) => event['name'] == 'create').length == 1, 'OHOS 父页 create 未重复');
    _require(!parent.any((event) => event['name'] == 'destroy'), 'OHOS 存活父页未收到 destroy');
  }

  void _ohosRequireSamePages(Map<String, dynamic> before, Map<String, dynamic> after, String name) {
    _require(
        before['topId'] == after['topId'] &&
            setEquals(_pages(before).map((p) => p['pageId']).toSet(), _pages(after).map((p) => p['pageId']).toSet()) &&
            setEquals(_engines(before), _engines(after)),
        name,
        {'before': before['engineIds'], 'after': after['engineIds'], 'topId': after['topId']});
  }

  Future<void> _ohosCloseById() async {
    await _atRoot();
    final baseline = await snapshot();
    final first = await _ohosOpenChild();
    final second = await _ohosOpenChild();
    final beforeUnknown = await snapshot();
    SJPageRouter.close(pageId: token('missing-page'), animated: false);
    _ohosRequireSamePages(beforeUnknown, await snapshot(), 'OHOS 未知 pageId 不关闭顶页');
    SJPageRouter.close(pageId: first.id, animated: false);
    await waitFor('OHOS 只关闭指定非顶页', () async {
      final value = await snapshot();
      return value['topId'] == second.id &&
          !_pages(value).any((p) => p['pageId'] == first.id) &&
          setEquals(_engines(value), {..._engines(baseline), second.id});
    });
    await _ohosCollectReleased({first.id});
    await _ohosValidateClosed({first.id});
    _require(_pages(await snapshot()).any((p) => p['pageId'] == second.id), 'OHOS 关闭非顶页后顶页仍在');
    SJPageRouter.close(pageId: second.id, animated: false);
    await _restored(baseline, removedIds: {first.id, second.id});
  }

  Future<void> _ohosMissingTargets() async {
    await _atRoot();
    final baseline = await snapshot();
    final first = await _ohosOpenChild();
    final second = await _ohosOpenChild();
    final before = await snapshot();
    final missing = 'sijia://flutter/missing/${token('target')}';
    SJPageRouter.closeForPageList(pageList: [missing], animated: false);
    _ohosRequireSamePages(before, await snapshot(), 'OHOS batch 未命中保持全部页面');
    SJPageRouter.backToPageURL(pageURL: missing, animated: false);
    _ohosRequireSamePages(before, await snapshot(), 'OHOS back 未命中保持全部页面');
    SJPageRouter.closeForPageList(pageList: [first.url, second.url], animated: false);
    await _restored(baseline, removedIds: {first.id, second.id});
  }

  Future<void> _ohosQueryDuplicate() async {
    await _atRoot();
    final baseline = await snapshot();
    final head = 'sijia://flutter/test/${token('query')}';
    final first = await _ohosOpenChild(url: '$head?value=first');
    final second = await _ohosOpenChild(url: '$head?value=second');
    final found = await SJPageRouter.findForPageURL(pageURL: '$head?lookup=other').timeout(const Duration(seconds: 8));
    _require(found == second.id, 'OHOS query 匹配最近同 URL 页面并返回单个 ID', {'actual': found, 'expected': second.id});
    SJPageRouter.closeForPageURL(pageURL: '$head?close=recent', animated: false);
    await waitFor('OHOS 只关闭最近的同 URL 页面', () async {
      final state = await snapshot();
      return state['topId'] == first.id && !_pages(state).any((page) => page['pageId'] == second.id);
    });
    _require(await SJPageRouter.findForPageURL(pageURL: head) == first.id, '关闭后仍能查到上一同 URL 页面');
    SJPageRouter.closeForPageList(pageList: [head, '$head?duplicate=1', host.request.url], animated: false);
    await _restored(baseline, removedIds: {first.id, second.id});
    _require(await SJPageRouter.findForPageURL(pageURL: head) == '', 'OHOS query 关闭后没有残留页面');
  }

  Future<void> _ohosOptionsRoundtrip() async {
    await _atRoot();
    final baseline = await snapshot();
    final child = await _ohosOpenChild(childAction: 'callback', expectedResults: 1, richOptions: true);
    final expected = _expected[child.token]!;
    await waitFor('OHOS Options 回调', () => expected.received.isNotEmpty);
    final value = await snapshot();
    final page = _pages(value).singleWhere((p) => p['pageId'] == child.id);
    final frames = (value['dartEvents'] as List).whereType<Map>().where((e) => e['pageId'] == child.id && e['event'] == 'page.firstFrame').toList();
    _require(frames.length == 1, 'OHOS 子页真实首帧一次');
    _require(
        _ohosSameData(page['request'], child.request), 'OHOS native 完整 request/options 往返保留 false', {'actual': page['request'], 'expected': child.request});
    _require(_ohosSameData(frames.single['request'], child.request), 'OHOS 子 Dart 首帧完整 request/options 保留 false', {'actual': frames.single['request']});
    _require(expected.received.length == 1 && _ohosSameData(expected.received.single['pageRouteRequest'], child.request),
        'OHOS 父 Dart 回调完整 request/options 保留 false 且一次', {'actual': expected.received});
    SJPageRouter.close(pageId: child.id, animated: false);
    await _restored(baseline, removedIds: {child.id});
  }

  Future<void> _ohosEntry() async {
    await _atRoot();
    final baseline = await snapshot();
    final child = await _ohosOpenChild(hostKind: 'entry', childAction: 'callback', expectedResults: 1);
    final expected = _expected[child.token]!;
    await waitFor('OHOS Entry onResult', () => expected.received.length == 1);
    final value = await snapshot();
    _require(_pages(value).singleWhere((p) => p['pageId'] == child.id)['kind'] == 'flutter', 'OHOS Entry 仍按 Flutter 页面审计 Dart 生命周期');
    final events = (value['nativeEvents'] as List).whereType<Map>().where((e) => e['pageId'] == child.id).map((e) => e['event']).toList();
    _require(events.contains('ohos.entry.create') && events.contains('ohos.entry.appear'), 'OHOS Entry 使用真实 Entry 宿主生命周期', {'events': events});
    SJPageRouter.close(pageId: child.id, animated: false);
    await _restored(baseline, removedIds: {child.id});
    await _atRoot();
    _require(expected.received.length == 1, 'OHOS Entry 回调未重复');
    _require(_engines(await snapshot()).contains(host.pageId) && !lifecycleEvents.any((e) => e['pageId'] == host.pageId && e['name'] == 'destroy'),
        'OHOS Entry 关闭保留原宿主与根引擎');
  }

  Future<void> _ohosStressCycle(int cycle, {required bool warmup}) async {
    await _atRoot();
    final baseline = await snapshot();
    final native = cycle % 3 == 2;
    final requestToken = token('ohos-${warmup ? 'warmup' : 'stress'}-$cycle');
    final expected = _ExpectedResult(requestToken, native ? 'native-result' : 'flutter-result', 1);
    _expected[requestToken] = expected;
    final url = native ? 'sijia://native/test?case=$requestToken' : 'sijia://flutter/test/$requestToken';
    // Exercise the real host even when SJPageRouter.open would push locally.
    await SJPageRoutePlugin.shared.open(_request(url, requestToken,
        body: native
            ? {'autoReturnMillis': 900, 'callbackCount': 1}
            : {
                'ohosHost': cycle % 3 == 0 ? 'entry' : 'ability',
                'childAction': 'callbackAndClose',
                'childDelayMillis': 700,
                'resultCount': 1,
                'autoTest': true
              })).timeout(const Duration(seconds: 8));
    var childId = '';
    await waitFor('OHOS 压力循环真实子页', () async {
      final value = await snapshot();
      final matches = _pages(value).where((p) => p['url'] == url);
      if (matches.isEmpty) return false;
      childId = matches.first['pageId'] as String;
      return value['topId'] == childId && (native || _engines(value).contains(childId));
    });
    await waitFor('OHOS 压力循环 onResult', () => expected.received.isNotEmpty);
    await _restored(baseline, removedIds: {childId});
    _require(expected.received.length == 1, 'OHOS 压力回调一次且无串线', {'cycle': cycle, 'warmup': warmup, 'token': requestToken});
    if (!native) _require((expected.received.single['info'] as Map)['childEngineId'] == childId, 'OHOS 压力回调来自实际子引擎', {'childId': childId});
  }

  Future<void> _ohosStressCheckpoint(String phase, int cycle) async {
    await host.diagnostic('collect');
    await waitFor('OHOS checkpoint 实际 weak 存活只保留根', () async {
      final value = await snapshot();
      return ['engineIds', 'engineAliveIds', 'controllerAliveIds', 'managerPageIds']
          .every((field) => value[field] is List && setEquals((value[field] as List).toSet(), {host.pageId}));
    }, timeout: const Duration(seconds: 20));
    final diagnostic = await host.diagnostic('checkpoint', {'label': '$phase-$cycle'});
    final value = await snapshot();
    final sample = <String, dynamic>{
      'runIndex': runIndex,
      'phase': phase,
      'cycle': cycle,
      'platform': 'ohos',
      'isolateId': host.isolateId,
      for (final field in ['engineIds', 'engineAliveIds', 'controllerAliveIds', 'managerPageIds', 'engineCreated', 'engineDestroyed']) field: value[field],
      'diagnostics': Map<String, dynamic>.of(diagnostic)..remove('snapshot'),
    };
    _ohosStressSamples.add(sample);
    host.event('stress.checkpoint', sample);
    await host.flush();
    for (final field in ['engineIds', 'engineAliveIds', 'controllerAliveIds', 'managerPageIds']) {
      _require(value[field] is List && setEquals((value[field] as List).toSet(), {host.pageId}), 'OHOS 压力阶段 $field 仅保留真实根对象',
          {'phase': phase, 'cycle': cycle, 'actual': value[field]});
    }
  }

  Future<void> _ohosStress() async {
    await _atRoot();
    await _ohosStressCheckpoint('baseline', 0);
    for (var cycle = 1; cycle <= 5; cycle++) {
      await _ohosStressCycle(cycle, warmup: true);
    }
    await _ohosStressCheckpoint('warmup', 0);
    for (var cycle = 1; cycle <= host.stressCycles; cycle++) {
      await _ohosStressCycle(cycle, warmup: false);
      if (cycle % 10 == 0 || cycle == host.stressCycles) await _ohosStressCheckpoint('measured', cycle);
    }
  }
}
