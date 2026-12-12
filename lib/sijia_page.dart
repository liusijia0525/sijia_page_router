import 'package:flutter/material.dart';
import 'package:sijia_base_kit/log/log.dart';
import 'package:sijia_page_router/page_route_request/page_route_request.dart';
import 'package:sijia_page_router/page_stack/page_stack.dart';
import 'package:sijia_page_router/sijia_page_router.dart' show SJPageRouter, SJHostLifecycleState;

abstract class SJPage extends StatefulWidget {
  SJPage({
    required this.pageId,
    required this.pageRouteRequest,
    super.key,
  }) : hostId = SJPageRouter.hostPageId ?? '';

  /// 宿主页面标识
  final String hostId;

  /// 页面标识（PageId）
  final String pageId;

  /// 路由信息
  final SJPageRouteRequest pageRouteRequest;
}

abstract class SJPageState<T extends SJPage> extends State<T> {
  /// Log
  static const String _tag = 'PageRouter';
  static const String _tag1 = 'SJPage';

  /// 宿主页面标识
  String get hostId => widget.hostId;

  /// 页面标识
  String get pageId => widget.pageId;

  /// 路由信息
  SJPageRouteRequest get pageRouteRequest => widget.pageRouteRequest;

  /// 获取宿主生命周期
  SJHostLifecycleState get hostLifecycle {
    return SJPageRouter.hostLifecycleState[hostId] ?? SJHostLifecycleState.unknown;
  }

  SJHostLifecycleState _lastHostLifecycle = SJHostLifecycleState.unknown;
  bool _hostLifecycleReady = false;
  bool _hostLifecycleCreated = false;
  bool _hostLifecycleDestroyed = false;

  @override
  void initState() {
    super.initState();
    if (SJPageRouter.printDebugLog) {
      SJLog.d('initState', {'hostId': hostId, 'pageId': pageId, 'url': pageRouteRequest.url}, tag: _tag, tag1: _tag1);
    }

    // Page Stack
    SJPageStack.add(this);

    // 等子类初始化及首帧构建完成，再补发订阅早于页面挂载时的生命周期。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _hostLifecycleReady = true;
      syncHostLifecycle(hostLifecycle);
    });
  }

  @override
  void dispose() {
    if (SJPageRouter.printDebugLog) {
      SJLog.d('dispose', {'hostId': hostId, 'pageId': pageId, 'url': pageRouteRequest.url}, tag: _tag, tag1: _tag1);
    }

    // Page Stack
    SJPageStack.remove(this);

    // Super
    super.dispose();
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
  }

  @override
  void didUpdateWidget(covariant T oldWidget) {
    super.didUpdateWidget(oldWidget);
    syncHostLifecycle(hostLifecycle);
  }

  /// 同步宿主生命周期
  void syncHostLifecycle(SJHostLifecycleState state) {
    if (!mounted || !_hostLifecycleReady || state == SJHostLifecycleState.unknown || state == _lastHostLifecycle) {
      return;
    }
    _lastHostLifecycle = state;

    if (state == SJHostLifecycleState.appear) {
      if (_hostLifecycleCreated == false) {
        syncHostLifecycle(SJHostLifecycleState.create);
        syncHostLifecycle(SJHostLifecycleState.appear);
        return;
      }
    }

    switch (state) {
      case SJHostLifecycleState.unknown:
        break;
      case SJHostLifecycleState.create:
        if (_hostLifecycleCreated == false) {
          _hostLifecycleCreated = true;
          onCreate();
        }
        break;
      case SJHostLifecycleState.appear:
        onAppear();
        break;
      case SJHostLifecycleState.disappear:
        onDisappear();
        break;
      case SJHostLifecycleState.destroy:
        if (_hostLifecycleDestroyed == false) {
          _hostLifecycleDestroyed = true;
          onDestroy();
        }
        break;
    }
  }

  /// 打开页面
  void onCreate() {
    if (SJPageRouter.printDebugLog) {
      SJLog.d('onCreate', {'hostId': hostId, 'pageId': pageId, 'url': pageRouteRequest.url}, tag: _tag, tag1: _tag1);
    }
  }

  /// 关闭页面
  void onDestroy() {
    if (SJPageRouter.printDebugLog) {
      SJLog.d('onDestroy', {'hostId': hostId, 'pageId': pageId, 'url': pageRouteRequest.url}, tag: _tag, tag1: _tag1);
    }
  }

  /// 页面在栈顶，显示
  void onAppear() {
    if (SJPageRouter.printDebugLog) {
      SJLog.d('onAppear', {'hostId': hostId, 'pageId': pageId, 'url': pageRouteRequest.url}, tag: _tag, tag1: _tag1);
    }
  }

  /// 页面不在栈顶，未显示
  void onDisappear() {
    if (SJPageRouter.printDebugLog) {
      SJLog.d('onDisappear', {'hostId': hostId, 'pageId': pageId, 'url': pageRouteRequest.url}, tag: _tag, tag1: _tag1);
    }
  }

  /// 收到回调
  void onResult(SJPageRouteRequest pageRouteRequest, String name, Map? info) {
    SJLog.i(
      'onResult',
      {'name': name, 'info': info, 'fromPageId': pageRouteRequest.fromPageId, 'fromFuncId': pageRouteRequest.fromFuncId},
      tag: _tag,
      tag1: _tag1,
    );
  }
}
