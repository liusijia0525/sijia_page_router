import 'package:flutter/foundation.dart';
import 'package:sijia_base_kit/sijia_base_kit.dart';
import 'package:sijia_page_router/page_route_request/page_route_request.dart';
import 'package:sijia_page_router/page_route_plugin/page_route_plugin.dart';
import 'package:sijia_page_router/page_stack/page_stack.dart';

export 'package:sijia_page_router/page_route_request/page_route_request.dart';
export 'package:sijia_page_router/page_stack/page_stack.dart';
export 'package:sijia_page_router/sijia_page.dart';

typedef SJPushFlutterPage = void Function(String pageId, SJPageRouteRequest pageRouteRequest);
typedef SJPopFlutterPage = void Function(String pageId);

class SJPageRouter {
  SJPageRouter._();

  /// 是否打印
  static bool _printDebugLog = false;

  static bool get printDebugLog => _printDebugLog;

  /// 是否使用共享引擎
  static bool useSharedEngine = false;

  /// 宿主页面标识
  static String? hostPageId;

  /// 宿主路由信息
  static SJPageRouteRequest? hostPageRouteRequest;

  /// 宿主生命周期状态
  static final Map<String, SJHostLifecycleState> hostLifecycleState = {};

  /// 打开一个Flutter页面
  static late SJPushFlutterPage _pushFlutterPage;
  static SJPushFlutterPage get pushFlutterPage => _pushFlutterPage;

  /// 关闭一个Flutter页面
  static late SJPopFlutterPage _popFlutterPage;
  static SJPopFlutterPage get popFlutterPage => _popFlutterPage;

  /// macOS 平台判断
  static bool get isMacOS => defaultTargetPlatform == TargetPlatform.macOS && !kIsWeb;

  /// 初始化模块
  static void initialize({
    bool printDebugLog = false,
    required SJPushFlutterPage pushFlutterPage,
    required SJPopFlutterPage popFlutterPage,
  }) {
    // 打印日志
    _printDebugLog = printDebugLog;
    // 打开一个Flutter页面
    _pushFlutterPage = pushFlutterPage;
    // 关闭一个Flutter页面
    _popFlutterPage = popFlutterPage;
    // Native监听
    SJPageRoutePlugin.shared.listenNativeEvent();
  }

  /// 获取页面信息
  static Future<Map<String, dynamic>> getPageInfo(String pageId) async {
    return await SJPageRoutePlugin.shared.getPageInfo(pageId);
  }

  /// 按 Flutter 路由的页面 pageId 查询原生宿主
  static Future<Map<String, dynamic>> getHostPageInfo(String pageId) {
    return SJPageRoutePlugin.shared.getHostPageInfo(pageId);
  }

  /// 页面跳转
  /// 单引擎和 macOS 平台，在当前窗口的 Navigator 中打开；其他平台，调用原生方法打开。
  static Future<void> open(SJPageRouteRequest pageRouteRequest) async {
    // fromPageId
    pageRouteRequest.fromPageId ??= SJPageStack.top()?.pageId ?? (isMacOS ? hostPageId : null) ?? '';
    // open
    if ((useSharedEngine || isMacOS) && pageRouteRequest.isFlutter()) {
      pushFlutterPage.call(SJUniqueKey.uuid(), pageRouteRequest);
      return;
    }
    await SJPageRoutePlugin.shared.open(pageRouteRequest);
  }

  /// 在 macOS，创建独立 Flutter Window 或 Native Window。
  static Future<void> openWindow(SJPageRouteRequest pageRouteRequest) async {
    if (!isMacOS) throw UnsupportedError('openWindow is supported on macOS');
    pageRouteRequest.fromPageId ??= SJPageStack.top()?.pageId ?? hostPageId;
    await SJPageRoutePlugin.shared.open(pageRouteRequest);
  }

  /// 发送回调
  static Future<void> sendPageRouteRespond({required SJPageRouteRequest pageRouteRequest, required String name, required Map info}) async {
    final String fromPageId = pageRouteRequest.fromPageId ?? '';
    if (fromPageId.isNotEmpty) {
      final source = SJPageStack.stack().where((page) => page.pageId == fromPageId).firstOrNull;
      if (source != null) {
        source.onResult(pageRouteRequest, name, info);
        return;
      }
    }
    await SJPageRoutePlugin.shared.sendPageRouteRespond(pageRouteRequest: pageRouteRequest, name: name, info: info);
  }

  /// 关闭页面。省略 [pageId] 时关闭当前宿主页。
  static void close({String? pageId, bool animated = true}) {
    if (isMacOS) {
      if (pageId != null && pageId != hostPageId && SJPageStack.stack().any((page) => page.pageId == pageId)) {
        popFlutterPage(pageId);
        return;
      }
    }
    SJPageRoutePlugin.shared.close(pageId: pageId ?? hostPageId ?? '', animated: animated);
  }

  /// 关闭指定页面
  static void closeForPageURL({required String pageURL, bool animated = false}) {
    SJPageRoutePlugin.shared.closeForPageURL(pageURL: pageURL, animated: animated);
  }

  /// 关闭多个页面
  static void closeForPageList({required List<String> pageList, bool animated = false}) {
    SJPageRoutePlugin.shared.closeForPageList(pageList: pageList, animated: animated);
  }

  /// 返回到某个页面
  static void backToPageURL({required String pageURL, bool animated = true}) {
    SJPageRoutePlugin.shared.backToPageURL(pageURL: pageURL, animated: animated);
  }

  /// 查找页面，返回PageId，为空(空串)则不存在
  static Future<String> findForPageURL({required String pageURL}) async {
    return await SJPageRoutePlugin.shared.findForPageURL(pageURL: pageURL);
  }

  /// 页面入栈
  static Future<void> didPush({
    required String pageId,
    required String pageName,
    required String prevPageId,
    required String prevPageName,
  }) {
    return SJPageRoutePlugin.shared.didPush(
      pageId: pageId,
      pageName: pageName,
      prevPageId: prevPageId,
      prevPageName: prevPageName,
    );
  }

  /// 页面出栈
  static Future<void> didPop({
    required String pageId,
    required String pageName,
    required String prevPageId,
    required String prevPageName,
  }) {
    return SJPageRoutePlugin.shared.didPop(
      pageId: pageId,
      pageName: pageName,
      prevPageId: prevPageId,
      prevPageName: prevPageName,
    );
  }

  /// 页面移除
  static Future<void> didRemove({
    required String pageId,
    required String pageName,
    required String prevPageId,
    required String prevPageName,
  }) {
    return SJPageRoutePlugin.shared.didRemove(
      pageId: pageId,
      pageName: pageName,
      prevPageId: prevPageId,
      prevPageName: prevPageName,
    );
  }

  /// 页面替换
  static Future<void> didReplace({
    required String newPageId,
    required String newPageName,
    required String oldPageId,
    required String oldPageName,
  }) {
    return SJPageRoutePlugin.shared.didReplace(
      newPageId: newPageId,
      newPageName: newPageName,
      oldPageId: oldPageId,
      oldPageName: oldPageName,
    );
  }

  /// 用户手势开始
  static Future<void> didStartUserGesture({
    required String pageId,
    required String pageName,
    required String prevPageId,
    required String prevPageName,
  }) {
    return SJPageRoutePlugin.shared.didStartUserGesture(
      pageId: pageId,
      pageName: pageName,
      prevPageId: prevPageId,
      prevPageName: prevPageName,
    );
  }

  /// 用户手势停止
  static Future<void> didStopUserGesture() {
    return SJPageRoutePlugin.shared.didStopUserGesture();
  }
}

/// Host lifecycle
enum SJHostLifecycleState {
  unknown(0),
  create(1),
  appear(2),
  disappear(3),
  destroy(4);

  const SJHostLifecycleState(this.value);

  final int value;
}
