import 'package:flutter/material.dart';
import 'package:sijia_page_router/sijia_page_router.dart';

import '../base/page_router/page_route_observer.dart';
import 'route_test_host.dart';

/// 用 route 对象标识维护 Dart 路由表，重名路由也不会互相覆盖。
class RouteTestObserver extends NavigatorObserver {
  RouteTestObserver(this.host, this.onFailure);

  final RouteTestHost host;
  final void Function(Object, StackTrace?) onFailure;
  final List<Route<dynamic>> _routes = [];
  Future<void> _pending = Future<void>.value();

  List<String> get names => _routes.map((route) => route.settings.name ?? '').toList();
  int get length => _routes.length;

  void _send(String event, {Route<dynamic>? route, Route<dynamic>? previous, Route<dynamic>? oldRoute}) {
    final args = <String, dynamic>{
      'event': event,
      'name': route?.settings.name,
      'previousName': previous?.settings.name,
      'oldName': oldRoute?.settings.name,
    };
    host.event('navigator.$event', {...args, 'routes': names});
    if (host.nativeRouting) {
      _pending = _pending.then((_) async {
        try {
          await _sendToRouter(event, route, previous, oldRoute);
        } catch (error, stack) {
          onFailure(error, stack);
        }
      });
    }
  }

  Future<void> _sendToRouter(String event, Route<dynamic>? route, Route<dynamic>? previous, Route<dynamic>? oldRoute) {
    final id = _pageId(route);
    final name = route?.settings.name ?? '';
    final previousId = _pageId(previous);
    final previousName = previous?.settings.name ?? '';
    return switch (event) {
      'push' => SJPageRouter.didPush(pageId: id, pageName: name, prevPageId: previousId, prevPageName: previousName),
      'pop' => SJPageRouter.didPop(pageId: id, pageName: name, prevPageId: previousId, prevPageName: previousName),
      'remove' => SJPageRouter.didRemove(pageId: id, pageName: name, prevPageId: previousId, prevPageName: previousName),
      'replace' => SJPageRouter.didReplace(
          newPageId: id, newPageName: name,
          oldPageId: _pageId(oldRoute), oldPageName: oldRoute?.settings.name ?? ''),
      'gestureStart' => SJPageRouter.didStartUserGesture(pageId: id, pageName: name, prevPageId: previousId, prevPageName: previousName),
      'gestureStop' => SJPageRouter.didStopUserGesture(),
      _ => throw ArgumentError.value(event),
    };
  }

  String _pageId(Route<dynamic>? route) {
    if (route == null) return '';
    final pageId = PageRouteObserver.parsePageId(route);
    return pageId.isEmpty ? identityHashCode(route).toString() : pageId;
  }

  Future<void> flush() => _pending;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _routes.add(route);
    _send('push', route: route, previous: previousRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _routes.remove(route);
    _send('pop', route: route, previous: previousRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _routes.remove(route);
    _send('remove', route: route, previous: previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (index >= 0 && newRoute != null) {
      _routes[index] = newRoute;
    }
    _send('replace', route: newRoute, oldRoute: oldRoute);
  }

  @override
  void didStartUserGesture(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didStartUserGesture(route, previousRoute);
    _send('gestureStart', route: route, previous: previousRoute);
  }

  @override
  void didStopUserGesture() {
    super.didStopUserGesture();
    _send('gestureStop');
  }
}
