import 'package:sijia_page_router_example/base/base_page/page_tracker/page_container.dart';
import 'package:sijia_page_router_example/base/base_page/page_tracker/page_duration.dart';
import 'package:sijia_page_router_example/base/page_router/page_route_observer.dart';

/// 页面埋点
class PageTrack {
  PageTrack({
    required this.pageId,
    required this.pageName,
  });

  /// 页面标识
  final String pageId;

  /// 页面名称
  final String pageName;

  /// 埋点追踪
  Trace? trace;

  /// 页面参数
  String openUrl = '';
  Map<String, dynamic> openArgs = <String, dynamic>{};

  /// 页面路径
  String routePath = '';
  String pagePath = '';

  /// 页面深度
  int routeDepth = 0;
  int pageDepth = 0;

  /// 上一个页面
  String prevPageName = '';

  /// 上一个页面 Container Path
  String prevContainerPath = '';
  String prevPrimaryTabName = '';
  String prevSecondaryTabName = '';
  String prevTertiaryTabName = '';

  /// 页面容器路径
  final PageContainer pageContainer = PageContainer(index: -1);
  String get pageContainerPath => pageContainer.selectedContainerPath;
  String get primaryTabName => pageContainer.selectedContainerPathList.firstOrNull?.name ?? '';
  String get secondaryTabName => pageContainer.selectedContainerPathList.length > 1 ? pageContainer.selectedContainerPathList[1].name : '';
  String get tertiaryTabName => pageContainer.selectedContainerPathList.length > 2 ? pageContainer.selectedContainerPathList[2].name : '';

  /// 页面名称（包含容器）
  String get pageNameWithContainer {
    final String pageContainerPath = this.pageContainerPath;
    final String normalizedPageName = PageRouteObserver.normalizedPageName(pageName);
    return '$normalizedPageName${pageContainerPath.isNotEmpty ? '($pageContainerPath)' : ''}';
  }

  /// 页面停留时长
  final PageDuration pageDuration = PageDuration();

  /// 搜索信息
  String searchId = '';
  String searchType = '';
  String searchKeyword = '';
  Map<String, dynamic> searchFilters = <String, dynamic>{};

  /// 用另一份埋点的内部属性更新自身（Widget 重建时复用，不替换 PageTrack 实例）
  void updateFromOldWidget(PageTrack other) {
    if (identical(this, other)) {
      return;
    }
    trace = other.trace;
    openUrl = other.openUrl;
    openArgs = Map<String, dynamic>.from(other.openArgs);
    routePath = other.routePath;
    pagePath = other.pagePath;
    routeDepth = other.routeDepth;
    pageDepth = other.pageDepth;
    prevPageName = other.prevPageName;
    prevContainerPath = other.prevContainerPath;
    prevPrimaryTabName = other.prevPrimaryTabName;
    prevSecondaryTabName = other.prevSecondaryTabName;
    prevTertiaryTabName = other.prevTertiaryTabName;
    pageContainer.updateFrom(other.pageContainer);
    pageDuration.updateFrom(other.pageDuration);
    searchId = other.searchId;
    searchType = other.searchType;
    searchKeyword = other.searchKeyword;
    searchFilters = Map<String, dynamic>.from(other.searchFilters);
  }
}

/// 埋点追踪
class Trace {
  Trace({
    required this.traceId,
    required this.traceType,
  });

  final String traceId;
  final String traceType;
  final Map<String, dynamic> extra = <String, dynamic>{};
}
