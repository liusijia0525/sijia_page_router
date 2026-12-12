import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import 'package:sijia_base_kit/log/log.dart';
import 'package:sijia_base_kit/network/network.dart';
import 'package:sijia_base_kit/platform_info/platform_info.dart';
import 'package:sijia_page_router/sijia_page.dart';
import 'package:sijia_page_router_example/base/base_page/page_tracker/page_duration.dart';
import 'package:sijia_page_router_example/base/base_page/page_tracker/page_ready.dart';
import 'package:sijia_page_router_example/base/base_page/page_tracker/page_track.dart';
import 'package:sijia_page_router_example/base/page_router/page_route_observer.dart';
import 'package:tuple/tuple.dart';

export 'package:flutter/material.dart';

/// 页面控制器
abstract class BasePageController {
  BasePageController({
    required this.pageId,
    required this.pageName,
    required this.pageControllerTag,
  });

  /// 页面标识
  final String pageId;

  /// 页面名称
  final String pageName;

  /// GetX Tag
  final String pageControllerTag;
}

/// Flutter页面基类
abstract class BasePage extends SJPage {
  BasePage({
    super.key,
    required super.pageId,
    required super.pageRouteRequest,
  }) {
    /// 页面埋点
    pageTrack = PageTrack(pageId: pageId, pageName: normalizedPageName);

    /// 进入页面时间
    pageReady.pageEnterAt = PageRouteObserver.readIntFromMap(Get.arguments, kPageEnterAt) ?? 0;

    /// 进入页面来源
    final String pageEnterSource = PageRouteObserver.readStringFromMap(Get.arguments, kPageEnterSource) ?? '';
    if (pageEnterSource.isNotEmpty) {
      pageTrack.openArgs['enter_source'] = pageEnterSource;
    }

    /// 搜索信息
    final String pageSearchId = PageRouteObserver.readStringFromMap(Get.arguments, kPageSearchId) ?? '';
    final String pageSearchType = PageRouteObserver.readStringFromMap(Get.arguments, kPageSearchType) ?? '';
    if (pageSearchId.isNotEmpty && pageSearchType.isNotEmpty) {
      pageTrack.openArgs['search_id'] = pageSearchId; // 哪一次搜索
      pageTrack.openArgs['search_type'] = pageSearchType; // 哪种搜索
    }
  }

  /// 页面参数
  static const String kPageEnterAt = '__BasePage_pageEnterAt__';
  static const String kPageEnterSource = '__BasePage_pageEnterSource__';
  static const String kPageSearchId = '__BasePage_pageSearchId__';
  static const String kPageSearchType = '__BasePage_pageSearchType__';

  /// 页面埋点
  late final PageTrack pageTrack;

  /// 页面加载耗时统计
  final PageReady pageReady = PageReady(page: '');

  /// 标准化页面名称（去掉前缀 /）
  String get normalizedPageName {
    return PageRouteObserver.normalizedPageName(pageRouteRequest.getUrlHostPath());
  }
}

abstract class BasePageState<T extends BasePage> extends SJPageState<T> with RouteAware {
  static const String _tag = 'PageRouter';
  static const String _tag1 = 'PageRoute';
  static const String _tag2 = 'BasePage';

  /// 页面根容器
  bool _isPageRootContainer = false;
  bool get isPageRootContainer {
    return _isPageRootContainer;
  }

  /// 是否已经触发 didPush
  bool hasDidPush = false;

  /// 是否已经触发 didPop
  bool hasDidPop = false;

  /// 首次渲染事件
  void onPageFirstRender() {
    widget.pageReady.onPageFirstRender();
  }

  /// 首次加载事件
  void onPageFirstLoad() {
    widget.pageReady.onPageFirstLoad();
  }

  @override
  void initState() {
    super.initState();

    /// 添加应用后台状态监听
    SJPlatformInfo.shared.inBackgroundNotifier.addListener(_didChangeInBackground);

    /// 首次渲染事件
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      onPageFirstRender();
    });
  }

  @override
  void dispose() {
    /// Log
    SJLog.d(
      'dispose(), widget: $widget',
      {
        'pageId': widget.pageId,
        'pageName': widget.normalizedPageName,
        'isPageRoot': isPageRootContainer,
      },
      tag: _tag,
      tag1: _tag1,
      tag2: _tag2,
    );

    /// 页面埋点：离开页面
    if (isPageRootContainer) {
      final PageDuration pageDurationTracker = widget.pageTrack.pageDuration;
      final int pageDuration = pageDurationTracker.getPageDuration();
      final Map<String, dynamic> args = {
        'prev_page': widget.pageTrack.prevPageName,
        'prev_tab_l1': widget.pageTrack.prevPrimaryTabName,
        'prev_tab_l2': widget.pageTrack.prevSecondaryTabName,
        'prev_tab_l3': widget.pageTrack.prevTertiaryTabName,
        'page_name': widget.pageTrack.pageName,
        'page_path': widget.pageTrack.pagePath,
        'page_depth': widget.pageTrack.pageDepth,
        'route_path': widget.pageTrack.routePath,
        'route_depth': widget.pageTrack.routeDepth,
        'duration': pageDuration,
      };
      if (widget.pageReady.pageFirstRenderAt > 0) {
        args['page_render_duration'] = widget.pageReady.pageFirstRenderAt - widget.pageReady.pageEnterAt;
      }
      if (widget.pageReady.pageFirstLoadAt > 0) {
        args['page_load_duration'] = widget.pageReady.pageFirstLoadAt - widget.pageReady.pageFirstRenderAt;
      }
      if (widget.pageTrack.openUrl.isNotEmpty) {
        args['url'] = widget.pageTrack.openUrl;
      }
      if (widget.pageTrack.openArgs.isNotEmpty) {
        args.addAll(widget.pageTrack.openArgs);
      }
      final Trace? trace = widget.pageTrack.trace;
      if (trace != null) {
        args.addAll(trace.extra);
        args['trace_id'] = trace.traceId;
        args['trace_type'] = trace.traceType;
      }
      pageDurationTracker.getPageTraffic().then((Tuple2<int, int> pageTraffic) async {
        args['network_type'] = (await SJNetwork.networkState()).value;
        args['network_uploaded'] = pageTraffic.item1;
        args['network_downloaded'] = pageTraffic.item2;
        args['network_uploaded_text'] = SJTrafficInfo.formatBytesToText(pageTraffic.item1);
        args['network_downloaded_text'] = SJTrafficInfo.formatBytesToText(pageTraffic.item2);
      }).catchError((Object error) {
        SJLog.e('getPageTraffic() error: $error', {'pageId': widget.pageId, 'pageName': widget.normalizedPageName}, tag: _tag, tag1: _tag1, tag2: _tag2);
      }).whenComplete(() {
        SJLog.ut('page_close', args);
      });
    }

    /// 取消页面路由监听
    PageRouteObserver.shared.unsubscribe(this);

    /// 移除应用后台状态监听
    SJPlatformInfo.shared.inBackgroundNotifier.removeListener(_didChangeInBackground);

    /// 释放状态
    super.dispose();
  }

  @override
  void didUpdateWidget(T oldWidget) {
    widget.pageTrack.updateFromOldWidget(oldWidget.pageTrack);
    widget.pageReady.updateFromOldWidget(oldWidget.pageReady);
    super.didUpdateWidget(oldWidget);
  }

  @override
  void activate() {
    super.activate();
  }

  @override
  void deactivate() {
    super.deactivate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      if (PageRouteObserver.parsePageId(route) == widget.pageId) {
        _isPageRootContainer = true;
      }

      /// 订阅页面路由监听
      PageRouteObserver.shared.subscribe(this, route);
    }
  }

  void _didChangeInBackground() {
    /// Check
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return;

    /// 应用进入后台或前台
    if (SJPlatformInfo.shared.inBackground) {
      /// 页面停留时长
      widget.pageTrack.pageDuration.didDisappear();
    } else {
      /// 页面停留时长
      widget.pageTrack.pageDuration.didAppear();
    }
  }

  /// Appear
  @override
  void didPush() {
    /// Check
    if (hasDidPush) {
      return;
    }
    hasDidPush = true;

    /// Log
    SJLog.d(
      'didPush(), widget: $widget',
      {
        'pageId': widget.pageId,
        'pageName': widget.normalizedPageName,
        'isPageRoot': isPageRootContainer,
      },
      tag: _tag,
      tag1: _tag1,
      tag2: _tag2,
    );

    /// 页面埋点：进入页面
    if (isPageRootContainer) {
      /// 上报埋点
      final PageTrack? prevPageTrack = PageRouteObserver.shared.prevPage?.pageTrack;
      widget.pageTrack.prevPageName = prevPageTrack?.pageName ?? '';
      widget.pageTrack.prevContainerPath = prevPageTrack?.pageContainerPath ?? '';
      widget.pageTrack.prevPrimaryTabName = prevPageTrack?.primaryTabName ?? '';
      widget.pageTrack.prevSecondaryTabName = prevPageTrack?.secondaryTabName ?? '';
      widget.pageTrack.prevTertiaryTabName = prevPageTrack?.tertiaryTabName ?? '';
      final List<String> routePathList = PageRouteObserver.shared.getPagePathList(onlyBasePage: false);
      widget.pageTrack.routePath = routePathList.join('/');
      widget.pageTrack.routeDepth = routePathList.length;
      final List<String> pagePathList = PageRouteObserver.shared.getPagePathList(onlyBasePage: true);
      widget.pageTrack.pagePath = pagePathList.join('/');
      widget.pageTrack.pageDepth = pagePathList.length;
      final Map<String, dynamic> args = {
        'prev_page': widget.pageTrack.prevPageName,
        'prev_tab_l1': widget.pageTrack.prevPrimaryTabName,
        'prev_tab_l2': widget.pageTrack.prevSecondaryTabName,
        'prev_tab_l3': widget.pageTrack.prevTertiaryTabName,
        'page_name': widget.pageTrack.pageName,
        'page_path': widget.pageTrack.pagePath,
        'page_depth': widget.pageTrack.pageDepth,
        'route_path': widget.pageTrack.routePath,
        'route_depth': widget.pageTrack.routeDepth,
      };
      if (widget.pageTrack.openUrl.isNotEmpty) {
        args['url'] = widget.pageTrack.openUrl;
      }
      if (widget.pageTrack.openArgs.isNotEmpty) {
        args.addAll(widget.pageTrack.openArgs);
      }
      final Trace? trace = PageRouteObserver.shared.trace;
      if (trace != null) {
        args.addAll(trace.extra);
        args['trace_id'] = trace.traceId;
        args['trace_type'] = trace.traceType;
      }
      SJLog.ut('page_open', args);
    }

    /// 页面停留时长
    widget.pageTrack.pageDuration.didAppear();
  }

  /// Disappear
  @override
  void didPushNext() {
    SJLog.d('didPushNext(), widget: $widget', {'uniqueId': widget.pageId, 'pageName': widget.normalizedPageName}, tag: _tag, tag1: _tag1, tag2: _tag2);

    /// 页面停留时长
    widget.pageTrack.pageDuration.didDisappear();
  }

  /// Appear
  @override
  void didPopNext() {
    SJLog.d('didPopNext(), widget: $widget', {'pageId': widget.pageId, 'pageName': widget.normalizedPageName}, tag: _tag, tag1: _tag1, tag2: _tag2);

    /// 页面停留时长
    widget.pageTrack.pageDuration.didAppear();
  }

  /// Disappear
  @override
  void didPop() {
    /// Check
    if (hasDidPop) {
      return;
    }
    hasDidPop = true;

    /// Log
    SJLog.d('didPop(), widget: $widget', {'pageId': widget.pageId, 'pageName': widget.normalizedPageName}, tag: _tag, tag1: _tag1, tag2: _tag2);

    /// 页面停留时长
    widget.pageTrack.pageDuration.didDisappear();
  }

  /// 获取页面停留时长
  int getPageDuration() {
    return widget.pageTrack.pageDuration.getPageDuration();
  }
}

/// 进入页面
class PageDidPushEvent {
  PageDidPushEvent(this.pageId);

  /// 页面标识
  final String pageId;
}

/// 离开页面
class PageDidPopEvent {
  PageDidPopEvent(this.pageId);

  /// 页面标识
  final String pageId;
}

/// 页面挂起
class PageDidSuspendEvent {
  PageDidSuspendEvent(this.pageId);

  /// 页面标识
  final String pageId;
}

/// 页面恢复
class PageDidResumeEvent {
  PageDidResumeEvent(this.pageId);

  /// 页面标识
  final String pageId;
}
