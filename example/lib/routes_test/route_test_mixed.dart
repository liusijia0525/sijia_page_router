part of 'route_test_controller.dart';

/// 每一跳由当前原生页面或当前 Flutter 引擎实际发起。
extension _MixedRouteCase on RouteTestController {
  String _mixedUrl(String id, String step) => switch (step) {
        'B' || 'D' => 'sijia://flutter/test/$id/$step',
        'C' || 'E' => 'sijia://native/test?mixed=$id&step=$step',
        _ => throw ArgumentError.value(step),
      };

  SJPageRouteRequest _mixedRequest(String id, String step, {required bool includeNativeE}) {
    return _request(_mixedUrl(id, step), '$id-$step', body: {
      'mixedRouteId': id,
      'mixedRouteStep': step,
      if (step == 'B' || (step == 'D' && includeNativeE)) ...{'childAction': 'mixedRoute', 'autoTest': true},
      if (step == 'B') 'mixedRouteIncludeNativeE': includeNativeE,
      if (step == 'C') 'mixedRouteNext': (_mixedRequest(id, 'D', includeNativeE: includeNativeE)..fromPageId = null).toJson(),
    });
  }

  Future<void> _openNextMixedRoute(RouteTestHome page) async {
    try {
      final body = page.pageRouteRequest.body;
      final id = body?['mixedRouteId'] as String;
      final next = switch (body?['mixedRouteStep']) {
        'B' => 'C',
        'D' => 'E',
        final stage => throw StateError('Invalid Flutter stage in mixed route: $stage'),
      };
      await waitFor('当前 Flutter 页已显示', () async {
        final state = await snapshot();
        return state['topId'] == page.pageId && state['isTransitioning'] != true;
      });
      final includeNativeE = body?['mixedRouteIncludeNativeE'] == true;
      await _open(_mixedRequest(id, next, includeNativeE: includeNativeE)..fromPageId = page.pageId);
    } catch (error, stack) {
      reportAsyncError(error, stack);
      await host.flush();
    }
  }

  Future<void> _runMixedRouteChain({bool stopAtFlutterD = false}) async {
    await _atRoot();
    final baseline = await snapshot();
    final id = token('mixed');
    final includeNativeE = !stopAtFlutterD;
    final stages = ['B', 'C', 'D', if (includeNativeE) 'E'];
    final urls = [for (final stage in stages) _mixedUrl(id, stage)];
    try {
      await _open(_mixedRequest(id, 'B', includeNativeE: includeNativeE));
      await waitFor('页面 ${stages.last} 显示', () async {
        final state = await snapshot();
        return state['isTransitioning'] != true &&
            _pages(state).any((page) => page['pageId'] == state['topId'] && page['url'] == urls.last);
      }, timeout: const Duration(seconds: 30));

      final state = await snapshot();
      final chain = _pages(state).where((page) => urls.contains(page['url'])).toList();
      _require(listEquals(chain.map((page) => page['url']).toList(), urls), '${stages.join(' → ')} 按顺序登记',
          {'expected': urls, 'actual': chain.map((page) => page['url']).toList()});
      final addedIds = chain.map((page) => page['pageId'] as String).toList();
      final pageIds = [host.pageId, ...addedIds];
      _require(pageIds.toSet().length == stages.length + 1 && _pages(state).length == _pages(baseline).length + stages.length,
          '每个页面使用独立的原生 pageId', {'pageIds': pageIds});
      _require(listEquals(chain.map((page) => page['kind']).toList(), ['flutter', 'native', 'flutter', if (includeNativeE) 'native']),
          '原生页面与 Flutter 页面类型正确');
      final flutterHostIds = {..._engines(baseline), addedIds[0], addedIds[2]};
      _require(setEquals(_engines(state), flutterHostIds), '引擎映射只包含 Flutter 页面', {'engineIds': state['engineIds']});
      if (stopAtFlutterD) {
        _require(state['engineInstanceCount'] == 3, 'A、B、D 的实际引擎实例数正确',
            {'expected': 3, 'actual': state['engineInstanceCount']});
        await waitFor('原生宿主收到 Flutter D 的初始 Navigator 路由', () async {
          final current = await snapshot();
          final page = _pages(current).singleWhere((page) => page['pageId'] == addedIds[2]);
          return (page['routes'] as List).contains('/');
        });
        _check(true, 'Flutter D 的初始 Navigator 路由已同步至原生宿主', {'pageId': addedIds[2]});
      }
      for (var index = 0; index < chain.length; index++) {
        final request = chain[index]['request'] as Map?;
        final body = request?['body'] as Map?;
        final stage = stages[index];
        _require(
          request?['fromPageId'] == pageIds[index] && request?['fromFuncId'] == '$id-$stage' && body?['mixedRouteId'] == id && body?['mixedRouteStep'] == stage,
          '页面 $stage 由上一页发起，路由参数完整',
          {'pageId': pageIds[index + 1], 'expectedSource': pageIds[index], 'request': request},
        );
      }

      if (host.isAndroid) {
        // B、C、D 被下一页覆盖，逐页返回时会重新显示一次。
        for (final pageId in addedIds.take(addedIds.length - 1)) {
          _androidLifecycleOverrides[pageId] = ['create', 'appear', 'disappear', 'appear', 'disappear', 'destroy'];
        }
      }
      for (var index = stages.length - 1; index >= 0; index--) {
        final stage = stages[index];
        final targetId = addedIds[index];
        if (host.isMacOS && stopAtFlutterD) {
          await waitFor('窗口 $stage 获得焦点并提交返回', () async {
            final reply = await host.diagnostic('commitTrackpadBack', {'pageId': targetId});
            if (reply['status'] == 'waitingForFocus') return false;
            _require(reply['status'] == 'submitted', '提交 $stage 的双指返回回调', {'status': reply['status']});
            return true;
          });
        } else {
          SJPageRouter.close(pageId: targetId, animated: false);
        }
        await waitFor('关闭 $stage 后返回上一页', () async {
          final state = await snapshot();
          return state['topId'] == pageIds[index] && state['isTransitioning'] != true && _pages(state).every((page) => page['pageId'] != targetId);
        });
      }
      await _restored(baseline, removedIds: addedIds.toSet());
      _check(true, '${[...stages.reversed, 'A'].join(' → ')} 逐页返回并移除子页');
    } catch (_) {
      // 失败时尝试清理已有子页，让其它测试仍可以从首页开始。
      if (host.autoRunCase.isEmpty) {
        SJPageRouter.backToPageURL(pageURL: host.request.url, animated: false);
      }
      rethrow;
    }
  }
}
