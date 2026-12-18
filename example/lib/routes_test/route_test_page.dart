import 'dart:async';
import 'dart:convert';

import 'package:sijia_page_router/sijia_page_router.dart';

import '../base/base_page/base_page.dart';
import 'route_test_controller.dart';

mixin _RouteTestLifecycle<T extends BasePage> on BasePageState<T> {
  RouteTestController get controller;

  @override
  void didPush() {
    super.didPush();
    controller.basePageLifecycle('didPush', pageId);
  }

  @override
  void didPushNext() {
    super.didPushNext();
    controller.basePageLifecycle('didPushNext', pageId);
  }

  @override
  void didPopNext() {
    super.didPopNext();
    controller.basePageLifecycle('didPopNext', pageId);
  }

  @override
  void didPop() {
    super.didPop();
    controller.basePageLifecycle('didPop', pageId);
  }
}

/// 原生页面根节点负责验证真实 SJPageState 生命周期和 onResult。
class RouteTestHome extends BasePage {
  RouteTestHome({required this.controller, required super.pageId, required super.pageRouteRequest, super.key});

  final RouteTestController controller;

  @override
  State<RouteTestHome> createState() => _RouteTestHomeState();
}

class _RouteTestHomeState extends BasePageState<RouteTestHome> with _RouteTestLifecycle<RouteTestHome> {
  bool _childStarted = false;

  @override
  RouteTestController get controller => widget.controller;
  bool get isChild => pageRouteRequest.getUrlHostPath().startsWith('flutter/test');

  @override
  void initState() {
    super.initState();
    controller.lifecycle('init', pageId: pageId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        controller.onFirstFrame(widget);
      }
    });
  }

  @override
  void onCreate() => controller.lifecycle('create', pageId: pageId);

  @override
  void onAppear() {
    controller.lifecycle('appear', pageId: pageId);
    if (isChild && !_childStarted) {
      _childStarted = true;
      // 等第一帧与原生 onAppear 同时成立后才允许子引擎发送结果、关闭自己。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(controller.runChildAction(widget));
        }
      });
      WidgetsBinding.instance.scheduleFrame();
    }
  }

  @override
  void onDisappear() => controller.lifecycle('disappear', pageId: pageId);

  @override
  void onDestroy() => controller.lifecycle('destroy', pageId: pageId);

  @override
  void onResult(SJPageRouteRequest pageRouteRequest, String name, Map? info) {
    controller.receiveResult(pageRouteRequest, name, info, pageId: pageId);
  }

  @override
  void dispose() {
    controller.lifecycle('dispose', pageId: pageId);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(_pageTitle)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SelectableText('engine / 原生页面 ID：$pageId', key: const ValueKey('engine-id')),
            Text('启动 URL：${pageRouteRequest.url}'),
            const SizedBox(height: 12),
            if (isChild) ..._childControls() else ..._rootControls(),
            const SizedBox(height: 20),
            Text('SJPageState.onResult：${controller.callbacks.length} 次', style: Theme.of(context).textTheme.titleMedium),
            const Text('原生 / 跨引擎回调在这里显示。Navigator.pop(result) 是独立返回通道。'),
            for (final result in controller.callbacks.reversed.take(8))
              Card(child: Padding(padding: const EdgeInsets.all(12), child: SelectableText(const JsonEncoder.withIndent('  ').convert(result)))),
            if (controller.lastSnapshot != null) ...[
              const SizedBox(height: 12),
              const Text('最近的真实原生状态'),
              SelectableText(const JsonEncoder.withIndent('  ').convert(controller.lastSnapshot)),
            ],
            const SizedBox(height: 12),
            Text('通过 ${controller.passed} / 失败 ${controller.failed}', key: const ValueKey('test-summary')),
            for (final check in controller.checks.reversed.where((value) => value['passed'] == false).take(8))
              Text('${check['case']}：${check['name']} ${check['error'] ?? ''}', style: const TextStyle(color: Colors.red)),
          ],
        ),
      ),
    );
  }

  String get _pageTitle {
    final stage = pageRouteRequest.body?['mixedRouteStep'];
    if (stage == 'B' || stage == 'D') return 'Flutter $stage';
    return isChild ? 'Flutter 测试子页' : 'SJ 路由真机测试';
  }

  List<Widget> _rootControls() => [
        Text(controller.status, key: const ValueKey('test-status')),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const ValueKey('run-all'),
          onPressed: controller.busy ? null : () => unawaited(controller.runAll()),
          icon: const Icon(Icons.play_arrow),
          label: const Text('依次运行全部真实场景'),
        ),
        if (!controller.host.nativeRouting) const Text('没有示例原生宿主：原生组不可用；Flutter 内部组仍可运行。', style: TextStyle(color: Colors.orange)),
        const SizedBox(height: 20),
        Text(
          controller.host.isMacOS
              ? 'AppKit 窗口'
              : '原生路由 · ${controller.host.nativePageName} / ${SJPageRouter.useSharedEngine ? '共享' : '独立'} Flutter 引擎',
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        Wrap(spacing: 8, children: [
          ..._manualPushButtons(),
          if (!controller.host.isAndroid && !controller.host.isMacOS) ...[
            OutlinedButton(
              onPressed: _nativeEnabled(() => controller.openManualPage(fromPageId: pageId, style: OpenStyle.present)),
              child: const Text('手动 present'),
            ),
            OutlinedButton(
              onPressed: _nativeEnabled(() => controller.openManualPage(fromPageId: pageId, style: OpenStyle.presentFullScreen)),
              child: const Text('手动全屏'),
            ),
          ],
          OutlinedButton(onPressed: _nativeEnabled(controller.refreshSnapshot), child: const Text('查看原生状态')),
        ]),
        for (final test in controller.cases.where((test) => test.native))
          OutlinedButton(
            key: ValueKey(test.id),
            onPressed: _nativeEnabled(() => controller.runOne(test)),
            child: Text('验证：${test.label}'),
          ),
        const SizedBox(height: 20),
        const Text('Flutter 内部路由 · 同一引擎 Navigator', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const Text('验证内部页面变化不会增加原生 VC / 引擎；observer 与原生 flutterRouteList 保持一致。'),
        OutlinedButton(
          key: const ValueKey('manual-internal'),
          onPressed: controller.busy ? null : () => unawaited(controller.openManualInternal()),
          child: const Text('手动 Navigator.push / pop(result)'),
        ),
        for (final test in controller.cases.where((test) => !test.native))
          OutlinedButton(
            key: ValueKey(test.id),
            onPressed: controller.busy ? null : () => unawaited(controller.runOne(test)),
            child: Text('验证：${test.label}'),
          ),
      ];

  VoidCallback? _nativeEnabled(Future<void> Function() action) => !controller.host.nativeRouting || controller.busy ? null : () => unawaited(action());

  List<Widget> _manualPushButtons() => [
        OutlinedButton(
          key: const ValueKey('manual-push-flutter'),
          onPressed: _nativeEnabled(() => controller.openManualPage(fromPageId: pageId)),
          child: Text(controller.host.isMacOS ? '当前窗口打开 Flutter 页面' : '手动 Push Flutter'),
        ),
        if (controller.host.isMacOS)
          OutlinedButton(
            onPressed: _nativeEnabled(() => controller.openManualPage(fromPageId: pageId, newWindow: true)),
            child: const Text('打开 Flutter 窗口'),
          ),
        OutlinedButton(
          key: const ValueKey('manual-push-native'),
          onPressed: _nativeEnabled(() => controller.openManualPage(fromPageId: pageId, native: true)),
          child: Text(controller.host.isMacOS ? '打开 Native 窗口' : '手动 Push Native'),
        ),
      ];

  List<Widget> _childControls() => [
        Text('fromPageId：${pageRouteRequest.fromPageId}\nfromFuncId：${pageRouteRequest.fromFuncId}'),
        Wrap(spacing: 8, children: _manualPushButtons()),
        FilledButton(
          onPressed: () => unawaited(controller.sendChildResults(widget)),
          child: const Text('向来源页发送 flutter-result（可重复）'),
        ),
        OutlinedButton(
          onPressed: () => controller.closeFlutterPage(pageId),
          child: Text(controller.isLocalFlutterPage(pageId) ? '关闭 Flutter 页面' : '关闭原生 Flutter 页面'),
        ),
        OutlinedButton(onPressed: () => unawaited(controller.openManualInternal()), child: const Text('在当前引擎 Navigator.push')),
      ];
}

/// 普通 Navigator 内部页，不与原生页面 ID 或原生关闭 API 混用。
class RouteTestInternalPage extends BasePage {
  RouteTestInternalPage({
    required this.controller,
    required super.pageId,
    required super.pageRouteRequest,
    required String routeName,
    super.key,
  });

  final RouteTestController controller;

  @override
  State<RouteTestInternalPage> createState() => _RouteTestInternalPageState();
}

class _RouteTestInternalPageState extends BasePageState<RouteTestInternalPage> with _RouteTestLifecycle<RouteTestInternalPage> {
  @override
  RouteTestController get controller => widget.controller;

  @override
  void onResult(SJPageRouteRequest request, String name, Map? info) {
    controller.receiveResult(request, name, info, pageId: pageId);
  }

  @override
  void initState() {
    super.initState();
    widget.controller.mountedInternalIds.add(widget.pageId);
    widget.controller.host.event('internal.init', {'pageId': widget.pageId, 'name': widget.normalizedPageName});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.controller.readyInternalIds.add(widget.pageId);
        widget.controller.host.event('internal.firstFrame', {'pageId': widget.pageId, 'name': widget.normalizedPageName});
      }
    });
  }

  @override
  void dispose() {
    widget.controller.mountedInternalIds.remove(widget.pageId);
    widget.controller.readyInternalIds.remove(widget.pageId);
    widget.controller.disposedInternalIds.add(widget.pageId);
    widget.controller.host.event('internal.dispose', {'pageId': widget.pageId, 'name': widget.normalizedPageName});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.normalizedPageName)),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          const Text('Flutter 内部页面，仍在原来的引擎 / 原生 VC 内。'),
          SelectableText('engineId：${widget.controller.host.pageId}\ninternal pageId：${widget.pageId}'),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('internal-return-result'),
            onPressed: () => Navigator.of(context).pop({'source': 'Navigator.pop', 'value': 42}),
            child: const Text('Navigator.pop(result: 42)'),
          ),
          OutlinedButton(onPressed: () => unawaited(widget.controller.openManualInternal()), child: const Text('继续 Navigator.push')),
        ]),
      );
}
