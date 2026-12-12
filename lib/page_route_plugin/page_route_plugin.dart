import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:sijia_base_kit/sijia_base_kit.dart';
import 'package:sijia_page_router/sijia_page.dart';
import 'package:sijia_page_router/page_route_request/page_route_request.dart';
import 'package:sijia_page_router/page_stack/page_stack.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:sijia_page_router/sijia_page_router.dart' show SJPageRouter, SJHostLifecycleState;

/// 平台插件
class SJPageRoutePlugin extends PlatformInterface {
  SJPageRoutePlugin() : super(token: _token);

  /// Log
  static const String _tag = 'PageRouter';
  static const String _tag1 = 'FlutterPagePlugin';

  /// Instance
  static final Object _token = Object();

  static SJPageRoutePlugin _instance = SJPageRoutePlugin();

  static SJPageRoutePlugin get shared => _instance;

  static set shared(SJPageRoutePlugin instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Channel
  final MethodChannel _methodChannel = const MethodChannel('SijiaPageMethodChannel');
  EventChannel? _eventChannel;

  /// 获取页面信息
  /// * [pageId]   必须
  Future<Map<String, dynamic>> getPageInfo(String pageId) async {
    final result = await _methodChannel.invokeMapMethod<String, dynamic>('getPageInfo', {'pageId': pageId});
    return result ?? {};
  }

  /// 根据 Flutter 路由的 [pageId] 查询其原生宿主页面信息。
  /// * [pageId]   必须
  Future<Map<String, dynamic>> getHostPageInfo(String pageId) async {
    final result = await _methodChannel.invokeMapMethod<String, dynamic>('getHostPageInfo', {'pageId': pageId});
    return result ?? {};
  }

  /// 打开页面
  /// * [url]   必须
  /// * [body]  可选
  Future<void> open(SJPageRouteRequest pageRouteRequest) async {
    SJLog.i('open', pageRouteRequest.toJson(), tag: _tag, tag1: _tag1);
    await _methodChannel.invokeMethod('open', pageRouteRequest.toJson());
  }

  /// 返回数据
  /// * [fromPageId]  必须
  /// * [name]        必须
  /// * [info]        可选
  Future<void> sendPageRouteRespond({required SJPageRouteRequest pageRouteRequest, required String name, Map? info = const {}}) async {
    if (name.isEmpty) {
      return;
    }
    Map event = {'pageRouteRequest': pageRouteRequest.toJson(), 'name': name, 'info': info};
    SJLog.i('sendPageRouteRespond', event, tag: _tag, tag1: _tag1);
    await _methodChannel.invokeMethod('sendPageRouteRespond', event);
  }

  /// 关闭当前页面
  /// * [pageId]  必须
  /// * [animated]  必须
  void close({required String pageId, required bool animated}) async {
    if (pageId.isEmpty) {
      return;
    }
    Map event = {'pageId': pageId, 'animated': animated};
    SJLog.i('close', event, tag: _tag, tag1: _tag1);
    await _methodChannel.invokeMethod('close', event);
  }

  /// 关闭指定页面
  /// * [pageURL]  必须
  /// * [animated]  必须
  void closeForPageURL({required String pageURL, required bool animated}) async {
    if (pageURL.isEmpty) {
      return;
    }
    Map event = {'pageURL': pageURL, 'animated': animated};
    SJLog.i('closeForPageURL', event, tag: _tag, tag1: _tag1);
    await _methodChannel.invokeMethod('closeForPageURL', event);
  }

  /// 关闭多个页面
  /// * [pageList]  必须
  /// * [animated]  必须
  void closeForPageList({required List<String> pageList, bool animated = false}) async {
    if (pageList.isEmpty) {
      return;
    }
    Map event = {'pageList': pageList, 'animated': animated};
    SJLog.i('closeForPageList', event, tag: _tag, tag1: _tag1);
    await _methodChannel.invokeMethod('closeForPageList', event);
  }

  /// 返回到某个页面
  /// * [pageURL]  必须
  /// * [animated]  必须
  void backToPageURL({required String pageURL, required bool animated}) async {
    if (pageURL.isEmpty) {
      return;
    }
    Map event = {'pageURL': pageURL, 'animated': animated};
    SJLog.i('backToPageURL', event, tag: _tag, tag1: _tag1);
    await _methodChannel.invokeMethod('backToPageURL', event);
  }

  /// 查找页面，返回PageId，为空(空串)则不存在
  /// * [pageURL]  必须
  Future<String> findForPageURL({required String pageURL}) async {
    if (pageURL.isEmpty) {
      return '';
    }
    Map event = {'pageURL': pageURL};
    SJLog.i('findForPageURL', event, tag: _tag, tag1: _tag1);
    String result = await _methodChannel.invokeMethod('findForPageURL', event);
    return result;
  }

  /// 页面入栈
  Future<void> didPush({
    required String pageId,
    required String pageName,
    required String prevPageId,
    required String prevPageName,
  }) async {
    final arguments = {
      'hostPageId': SJPageRouter.hostPageId ?? '',
      'pageId': pageId,
      'pageName': pageName,
      'prevPageId': prevPageId,
      'prevPageName': prevPageName,
    };
    if (SJPageRouter.printDebugLog) {
      SJLog.d('didPush', arguments, tag: _tag, tag1: _tag1);
    }
    await _methodChannel.invokeMethod('FlutterNavigator-didPush', arguments);
  }

  /// 页面出栈
  Future<void> didPop({
    required String pageId,
    required String pageName,
    required String prevPageId,
    required String prevPageName,
  }) async {
    final arguments = {
      'hostPageId': SJPageRouter.hostPageId ?? '',
      'pageId': pageId,
      'pageName': pageName,
      'prevPageId': prevPageId,
      'prevPageName': prevPageName,
    };
    if (SJPageRouter.printDebugLog) {
      SJLog.d('didPop', arguments, tag: _tag, tag1: _tag1);
    }
    await _methodChannel.invokeMethod('FlutterNavigator-didPop', arguments);
  }

  /// 页面移除
  Future<void> didRemove({
    required String pageId,
    required String pageName,
    required String prevPageId,
    required String prevPageName,
  }) async {
    final arguments = {
      'hostPageId': SJPageRouter.hostPageId ?? '',
      'pageId': pageId,
      'pageName': pageName,
      'prevPageId': prevPageId,
      'prevPageName': prevPageName,
    };
    if (SJPageRouter.printDebugLog) {
      SJLog.d('didRemove', arguments, tag: _tag, tag1: _tag1);
    }
    await _methodChannel.invokeMethod('FlutterNavigator-didRemove', arguments);
  }

  /// 页面替换
  Future<void> didReplace({
    required String newPageId,
    required String newPageName,
    required String oldPageId,
    required String oldPageName,
  }) async {
    final arguments = {
      'hostPageId': SJPageRouter.hostPageId ?? '',
      'newPageId': newPageId,
      'newPageName': newPageName,
      'oldPageId': oldPageId,
      'oldPageName': oldPageName,
    };
    if (SJPageRouter.printDebugLog) {
      SJLog.d('didReplace', arguments, tag: _tag, tag1: _tag1);
    }
    await _methodChannel.invokeMethod('FlutterNavigator-didReplace', arguments);
  }

  /// 用户手势开始
  Future<void> didStartUserGesture({
    required String pageId,
    required String pageName,
    required String prevPageId,
    required String prevPageName,
  }) async {
    final arguments = {
      'hostPageId': SJPageRouter.hostPageId ?? '',
      'pageId': pageId,
      'pageName': pageName,
      'prevPageId': prevPageId,
      'prevPageName': prevPageName,
    };
    if (SJPageRouter.printDebugLog) {
      SJLog.d('didStartUserGesture', arguments, tag: _tag, tag1: _tag1);
    }
    await _methodChannel.invokeMethod('FlutterNavigator-didStartUserGesture', arguments);
  }

  /// 用户手势停止
  Future<void> didStopUserGesture() async {
    final arguments = {'hostPageId': SJPageRouter.hostPageId ?? ''};
    if (SJPageRouter.printDebugLog) {
      SJLog.d('didStopUserGesture', arguments, tag: _tag, tag1: _tag1);
    }
    await _methodChannel.invokeMethod('FlutterNavigator-didStopUserGesture', arguments);
  }

  /// listen Native Event
  /// Receive Broadcast from Native
  void listenNativeEvent() {
    _methodChannel.setMethodCallHandler(_onMethodCall);
    if (_eventChannel == null) {
      _eventChannel = const EventChannel('SijiaPageEventChannel');
      _eventChannel!.receiveBroadcastStream().listen(
        (dynamic data) {
          /// Event
          if (data is Map) {
            final Map map = data;
            _onEvent(map);
          } else if (data is String) {
            final Map map = jsonDecode(data);
            _onEvent(map);
          } else {
            SJLog.e('The data type is ${data.runtimeType}', null, tag: _tag, tag1: _tag1);
          }
        },
        onError: (dynamic error) {
          /// Error
          SJLog.e('listenNativeEvent is error=${error.toString()}', null, tag: _tag, tag1: _tag1);
        },
        cancelOnError: true,
      );
    }
  }

  /// 处理Native调用
  Future<dynamic> _onMethodCall(MethodCall call) async {
    if (call.method == 'pop') {
      final page = SJPageStack.top();
      if (page == null || !page.mounted) {
        return false;
      }
      if (call.arguments['pageId'] == page.hostId) {
        // maybePop 同时处理当前 Navigator 的弹层和 PopScope。
        final navigator = Navigator.maybeOf(page.context);
        return navigator == null ? null : await navigator.maybePop();
      }
    }
    return null;
  }

  /// 收到Native事件
  void _onEvent(final Map map) {
    SJLog.d('onEvent', map, tag: _tag, tag1: _tag1);
    if (map['name'] != null && map['name'] is String) {
      final String name = map['name'] ?? '';
      final Map info = map['info'] ?? {};
      switch (name) {
        case 'onCreate':
          final String? pageId = info.getString('pageId');
          final Map? request = info.getMap('pageRouteRequest');
          if (pageId == null || pageId.isEmpty || request == null || request.isEmpty) {
            break;
          }
          SJPageRouter.hostPageId = pageId;
          SJPageRouter.hostPageRouteRequest = SJPageRouteRequest.fromJson(request);
          _onHostLifecycle(pageId, SJHostLifecycleState.create);
          if (SJPageRouter.useSharedEngine) {
            SJPageRouter.pushFlutterPage.call(pageId, SJPageRouter.hostPageRouteRequest!);
          }
          break;
        case 'onDestroy':
          final String pageId = info.getString('pageId') ?? '';
          if (pageId.isEmpty) {
            break;
          }
          try {
            _onHostLifecycle(pageId, SJHostLifecycleState.destroy);
          } finally {
            if (SJPageRouter.useSharedEngine) {
              SJPageRouter.popFlutterPage.call(pageId);
            }
            unawaited(_acknowledgeDestroy(pageId));
          }
          break;
        case 'onAppear':
          final String? pageId = info.getString('pageId');
          final Map? request = info.getMap('pageRouteRequest');
          if (pageId == null || pageId.isEmpty || request == null || request.isEmpty) {
            break;
          }
          SJPageRouter.hostPageId = pageId;
          SJPageRouter.hostPageRouteRequest = SJPageRouteRequest.fromJson(request);
          _onHostLifecycle(pageId, SJHostLifecycleState.appear);
          break;
        case 'onDisappear':
          final String pageId = info.getString('pageId') ?? '';
          _onHostLifecycle(pageId, SJHostLifecycleState.disappear);
          break;
        case 'onResult':
          _onResult(info);
          break;
        default:
          SJLog.d('SijiaPageEventChannel.name=$name', info, tag: _tag, tag1: _tag1);
          throw NoSuchMethodError;
      }
    } else {
      SJLog.e('name is null', null, tag: _tag, tag1: _tag1);
    }
  }

  /// 同步宿主生命周期
  void _onHostLifecycle(String hostPageId, SJHostLifecycleState state) {
    if (hostPageId.isEmpty) {
      return;
    }
    SJPageRouter.hostLifecycleState[hostPageId] = state;
    for (final page in SJPageStack.stack()) {
      if (page.hostId == hostPageId) {
        page.syncHostLifecycle(state);
      }
    }
  }

  /// 同步销毁回调结束后，通知原生端解除该页面的引擎映射。
  Future<void> _acknowledgeDestroy(String pageId) async {
    try {
      await _methodChannel.invokeMethod<void>('acknowledgeDestroy', {'pageId': pageId});
    } catch (error) {
      if (error is PlatformException && error.code == 'sijia_page_router_plugin_detached') {
        SJLog.d('acknowledgeDestroy: native plugin detached', {'pageId': pageId}, tag: _tag, tag1: _tag1);
        return;
      }
      SJLog.e('acknowledgeDestroy is error=${error.toString()}', null, tag: _tag, tag1: _tag1);
    }
  }

  /// 收到返回数据
  void _onResult(final dynamic data) {
    // Parameter
    final SJPageRouteRequest pageRouteRequest = SJPageRouteRequest.fromJson(data['pageRouteRequest'] ?? {});
    final String pageId = pageRouteRequest.fromPageId ?? '';
    final String name = data['name'] ?? '';
    final Map info = data['info'] ?? {};

    // Dispatch
    final SJPageState? page = SJPageStack.getPageState(pageId);
    page?.onResult(pageRouteRequest, name, info);
  }
}
