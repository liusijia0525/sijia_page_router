import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:sijia_page_router_example/base/base.dart';
import 'package:sijia_page_router_example/base/base_page/base_page.dart';
import 'package:sijia_page_router_example/base/base_page/page_tracker/page_track.dart';
import 'package:sijia_page_router_example/base/page_router/page_router.dart';

/// 页面路由观察者
class PageRouteObserver extends RouteObserver<ModalRoute<dynamic>> {
  static const String _tag = 'PageRouter';
  static const String _tag1 = 'PageRoute';
  static const String _tag2 = 'PageRouteObserver';

  PageRouteObserver._internal();

  static PageRouteObserver? _instance;

  /// 示例自动回归通过自己的观察者发送原生事件。
  bool forwardToNative = true;

  static PageRouteObserver get shared => _getInstance();

  factory PageRouteObserver() => _getInstance();

  static PageRouteObserver _getInstance() {
    return _instance ??= PageRouteObserver._internal();
  }

  /// 标准化页面名称：
  /// 1. 去掉开头的 `/`,          例如 `/user/wallet` → `user:wallet`
  /// 2. 把 `/` 换成 `:`，        例如 `user/wallet` → `user:wallet`
  /// 3. 去掉 `?` 及之后的 query， 例如 `user:wallet?id=1` → `user:wallet`
  /// 4. 空字符串返回 `unknown`，  例如 `''` → `unknown`
  static String normalizedPageName(String name) {
    while (name.startsWith('/')) {
      name = name.substring(1);
    }
    name = name.replaceAll('/', ':');
    if (name.contains('?')) {
      name = name.split('?').first;
    }
    if (name.isEmpty) {
      return 'unknown';
    }
    return name;
  }

  /// 获取页面标识
  static String parsePageId(Route<dynamic>? route) {
    if (route == null) {
      return '';
    }
    String pageId = '';
    if (route.settings.arguments is Map) {
      pageId = readStringFromMap(route.settings.arguments, PageRouter.kPageIdKey) ?? '';
    }
    return pageId;
  }

  /// 获取页面名称（标准化页面名称：去掉前缀 / 和 ? 后面的参数）
  static String parsePageName(Route<dynamic>? route) {
    if (route == null) {
      return '';
    }
    String pageName = '';
    if (route.settings.arguments is Map) {
      pageName = readStringFromMap(route.settings.arguments, PageRouter.kPageNameKey) ?? '';
    }
    if (pageName.isEmpty) {
      pageName = route.settings.name ?? '';
    }
    return normalizedPageName(pageName);
  }

  /// 从 Map 中读取「字符串」
  static String? readStringFromMap(dynamic source, String key) {
    if (source is! Map) return null;

    final dynamic value = source[key];
    if (value is String && value.isNotEmpty) {
      return value;
    }

    return null;
  }

  /// 从 Map 中读取「整数」
  static int? readIntFromMap(dynamic source, String key) {
    if (source is! Map) return null;

    final dynamic value = source[key];
    if (value is int) {
      return value;
    }
    if (value is String && value.isNotEmpty) {
      return int.tryParse(value);
    }

    return null;
  }

  /// 从 Map 中读取「浮点数」
  static double? readDoubleFromMap(dynamic source, String key) {
    if (source is! Map) return null;

    final dynamic value = source[key];
    if (value is double) {
      return value;
    }
    if (value is int) {
      return value.toDouble();
    }
    if (value is String && value.isNotEmpty) {
      return double.tryParse(value);
    }

    return null;
  }

  /// 绑定的根 Navigator（与 [App.materialKey] 对应）
  NavigatorState? _navigator;

  /// 路由栈
  final List<Route<dynamic>> _stack = <Route<dynamic>>[];

  /// 获取路由栈（只读拷贝）
  List<Route<dynamic>> get stack => List<Route<dynamic>>.unmodifiable(_stack);

  /// 获取栈路径列表
  List<String> getPagePathList({bool onlyBasePage = false}) {
    List<String> list = <String>[];
    for (final Route<dynamic> route in stack) {
      final String pageId = parsePageId(route);
      final String pageName = parsePageName(route);
      if (onlyBasePage) {
        BasePage? basePage = getPage(pageId);
        if (basePage != null) {
          list.add(basePage.pageTrack.pageNameWithContainer);
        }
      } else {
        list.add(pageName);
      }
    }
    return list;
  }

  /// 获取栈路径
  String getPagePath({bool onlyBasePage = false}) {
    StringBuffer path = StringBuffer();
    for (final Route<dynamic> route in _stack) {
      final String pageId = parsePageId(route);
      final String pageName = parsePageName(route);
      if (onlyBasePage) {
        BasePage? basePage = getPage(pageId);
        if (basePage != null) {}
      } else {
        if (pageName.isEmpty) {
          path.write('/unknown');
        } else {
          path.write('/$pageName');
        }
      }
    }
    return path.toString();
  }

  /// 获取栈深度
  int getPageDepth({bool onlyBasePage = false}) {
    return getPagePathList(onlyBasePage: onlyBasePage).length;
  }

  /// 是否包含页面
  bool hasRouteWithPageId(String pageId) {
    if (pageId.isEmpty) {
      return false;
    }
    for (final Route<dynamic> route in _stack) {
      if (parsePageId(route) == pageId) {
        return true;
      }
    }
    return false;
  }

  /// 根据页面标识获取页面
  BasePage? getPage(String pageId) {
    return pageId.isEmpty ? null : SJPageStack.getPage<BasePage>(pageId);
  }

  /// 获取栈顶页面
  BasePage? get topPage {
    return getPage(topPageId);
  }

  /// 获取栈顶页面标识
  String get topPageId {
    return parsePageId(_stack.lastOrNull);
  }

  /// 获取栈顶页面名称
  String get topPageName {
    return parsePageName(_stack.lastOrNull);
  }

  /// 获取上一个页面
  BasePage? get prevPage {
    return getPage(prevPageId);
  }

  /// 获取上一个页面标识
  String get prevPageId {
    return _stack.length > 1 ? parsePageId(_stack[_stack.length - 2]) : '';
  }

  /// 获取上一个页面名称
  String get prevPageName {
    return _stack.length > 1 ? parsePageName(_stack[_stack.length - 2]) : '';
  }

  /// 埋点追踪
  Trace? get trace {
    for (final Route<dynamic> route in _stack) {
      final String pageId = parsePageId(route);
      final BasePage? page = getPage(pageId);
      if (page?.pageTrack.trace != null) {
        return page?.pageTrack.trace;
      }
    }
    return null;
  }

  /// 绑定 [App.materialKey] 对应的 Navigator
  void scheduleBindNavigator(GlobalKey<NavigatorState> navigatorKey) {
    if (_navigator != null) {
      return;
    }
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _bindNavigator(navigatorKey.currentState);
    });
  }

  /// 是否属于绑定的 Navigator（引用相等）
  bool belongsToBoundNavigator(Route<dynamic> route) {
    if (_navigator == null) {
      return true;
    }
    final NavigatorState? nav = route.navigator;
    return identical(nav, _navigator);
  }

  /// 绑定 Navigator
  void _bindNavigator(NavigatorState? navigatorState) {
    if (navigatorState == null) {
      return;
    }
    if (identical(_navigator, navigatorState)) {
      return;
    }
    _navigator = navigatorState;
  }

  /// 是否为当前栈顶（引用相等）
  bool isTopRoute(Route<dynamic> route) {
    return identical(_stack.lastOrNull, route);
  }

  void _pushRoute(Route<dynamic>? route) {
    if (route == null) {
      return;
    }
    if (!belongsToBoundNavigator(route)) {
      return;
    }
    _stack.remove(route);
    _stack.add(route);
  }

  void _removeRoute(Route<dynamic>? route) {
    if (route == null) {
      return;
    }
    _stack.remove(route);
  }

  void _replaceRoute(Route<dynamic>? oldRoute, Route<dynamic>? newRoute) {
    if (oldRoute == null) {
      _pushRoute(newRoute);
      return;
    }

    int oldIndex = _stack.indexOf(oldRoute);

    if (newRoute != null) {
      final int newIndex = _stack.indexOf(newRoute);
      if (newIndex >= 0) {
        _stack.removeAt(newIndex);
        if (oldIndex > newIndex) {
          oldIndex -= 1;
        }
      }
    }

    if (oldIndex >= 0) {
      if (newRoute != null && belongsToBoundNavigator(newRoute)) {
        _stack[oldIndex] = newRoute;
      } else {
        _stack.removeAt(oldIndex);
      }
      return;
    }

    _pushRoute(newRoute);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _pushRoute(route);
    super.didPush(route, previousRoute);
    final String pageId = parsePageId(route);
    final String pageName = parsePageName(route);
    final String prevPageId = parsePageId(previousRoute);
    final String prevPageName = parsePageName(previousRoute);
    SJLog.i(
      'didPush',
      {'pageId': pageId, 'pageName': pageName, 'prevPageId': prevPageId, 'prevPageName': prevPageName},
      tag: _tag,
      tag1: _tag1,
      tag2: _tag2,
    );
    if (forwardToNative) {
      SJPageRouter.didPush(pageId: pageId, pageName: pageName, prevPageId: prevPageId, prevPageName: prevPageName);
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _removeRoute(route);
    super.didPop(route, previousRoute);
    final String pageId = parsePageId(route);
    final String pageName = parsePageName(route);
    final String prevPageId = parsePageId(previousRoute);
    final String prevPageName = parsePageName(previousRoute);
    SJLog.i(
      'didPop',
      {'pageId': pageId, 'pageName': pageName, 'prevPageId': prevPageId, 'prevPageName': prevPageName},
      tag: _tag,
      tag1: _tag1,
      tag2: _tag2,
    );
    if (forwardToNative) {
      SJPageRouter.didPop(pageId: pageId, pageName: pageName, prevPageId: prevPageId, prevPageName: prevPageName);
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _removeRoute(route);
    super.didRemove(route, previousRoute);
    final String pageId = parsePageId(route);
    final String pageName = parsePageName(route);
    final String prevPageId = parsePageId(previousRoute);
    final String prevPageName = parsePageName(previousRoute);
    SJLog.i(
      'didRemove',
      {'pageId': pageId, 'pageName': pageName, 'prevPageId': prevPageId, 'prevPageName': prevPageName},
      tag: _tag,
      tag1: _tag1,
      tag2: _tag2,
    );
    if (forwardToNative) {
      SJPageRouter.didRemove(pageId: pageId, pageName: pageName, prevPageId: prevPageId, prevPageName: prevPageName);
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _replaceRoute(oldRoute, newRoute);
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    final String newPageId = parsePageId(newRoute);
    final String newPageName = parsePageName(newRoute);
    final String oldPageId = parsePageId(oldRoute);
    final String oldPageName = parsePageName(oldRoute);
    SJLog.i(
      'didReplace',
      {'newPageId': newPageId, 'newPageName': newPageName, 'oldPageId': oldPageId, 'oldPageName': oldPageName},
      tag: _tag,
      tag1: _tag1,
      tag2: _tag2,
    );
    if (forwardToNative) {
      SJPageRouter.didReplace(newPageId: newPageId, newPageName: newPageName, oldPageId: oldPageId, oldPageName: oldPageName);
    }
  }

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    _pushRoute(topRoute);
    super.didChangeTop(topRoute, previousTopRoute);
    final String newTopId = parsePageId(topRoute);
    final String newTopName = parsePageName(topRoute);
    final String prevTopId = parsePageId(previousTopRoute);
    final String prevTopName = parsePageName(previousTopRoute);
    SJLog.d(
      'didChangeTop',
      {'newTopId': newTopId, 'newTopName': newTopName, 'prevTopId': prevTopId, 'prevTopName': prevTopName},
      tag: _tag,
      tag1: _tag1,
      tag2: _tag2,
    );
  }

  @override
  void didStartUserGesture(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didStartUserGesture(route, previousRoute);
    final String pageId = parsePageId(route);
    final String pageName = parsePageName(route);
    final String prevPageId = parsePageId(previousRoute);
    final String prevPageName = parsePageName(previousRoute);
    if (kDebugMode) {
      SJLog.d(
        'didStartUserGesture',
        {'pageId': pageId, 'pageName': pageName, 'prevPageId': prevPageId, 'prevPageName': prevPageName},
        tag: _tag,
        tag1: _tag1,
        tag2: _tag2,
      );
    }
    if (forwardToNative) {
      SJPageRouter.didStartUserGesture(pageId: pageId, pageName: pageName, prevPageId: prevPageId, prevPageName: prevPageName);
    }
  }

  @override
  void didStopUserGesture() {
    super.didStopUserGesture();
    if (kDebugMode) {
      SJLog.d('didStopUserGesture', null, tag: _tag, tag1: _tag1, tag2: _tag2);
    }
    if (forwardToNative) {
      SJPageRouter.didStopUserGesture();
    }
  }
}
