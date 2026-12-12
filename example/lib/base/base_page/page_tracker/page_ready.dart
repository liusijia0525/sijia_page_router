import 'package:sijia_base_kit/log/log.dart';
import 'package:sijia_base_kit/utils/task_runner/run_once.dart';

/// 页面加载耗时统计
class PageReady {
  PageReady({required this.page});

  final String page;

  /// 首次渲染事件
  SJRunOnce _pageFirstRenderEvent = SJRunOnce();

  /// 首次加载事件
  SJRunOnce _pageFirstLoadEvent = SJRunOnce();

  /// 进入页面时间
  int pageEnterAt = 0;

  /// 首次渲染时间
  int pageFirstRenderAt = 0;

  /// 首次加载时间
  int pageFirstLoadAt = 0;

  /// 用另一份加载耗时统计的内部状态更新自身（Widget 重建时复用）
  void updateFromOldWidget(PageReady other) {
    if (identical(this, other)) {
      return;
    }
    _pageFirstRenderEvent = other._pageFirstRenderEvent;
    _pageFirstLoadEvent = other._pageFirstLoadEvent;
    pageEnterAt = other.pageEnterAt;
    pageFirstRenderAt = other.pageFirstRenderAt;
    pageFirstLoadAt = other.pageFirstLoadAt;
  }

  /// 进入页面
  void onPageEnter() {
    pageEnterAt = DateTime.now().millisecondsSinceEpoch;
  }

  /// 首次渲染
  void onPageFirstRender({bool report = false}) {
    if (pageEnterAt > 0) {
      _pageFirstRenderEvent.runSync(() {
        pageFirstRenderAt = DateTime.now().millisecondsSinceEpoch;
        if (report) {
          _sendReadyEvent();
        }
      });
    }
  }

  /// 首次加载
  void onPageFirstLoad({bool report = false}) {
    if (pageFirstRenderAt > 0) {
      _pageFirstLoadEvent.runSync(() {
        pageFirstLoadAt = DateTime.now().millisecondsSinceEpoch;
        if (report) {
          _sendReadyEvent();
        }
      });
    }
  }

  /// 上报埋点
  void _sendReadyEvent() {
    if (page.isEmpty) return;
    final Map<String, dynamic> args = {};
    if (pageEnterAt > 0 && pageFirstRenderAt > pageEnterAt) {
      args['page_render_duration'] = pageFirstRenderAt - pageEnterAt;
    }
    if (pageFirstRenderAt > 0 && pageFirstLoadAt > pageFirstRenderAt) {
      args['page_load_duration'] = pageFirstLoadAt - pageFirstRenderAt;
    }
    if (args.isNotEmpty) {
      SJLog.ut('${page}_ready', args);
    }
  }
}
