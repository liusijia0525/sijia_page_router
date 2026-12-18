import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sijia_base_kit/log/log.dart';
import 'package:sijia_invoke/sijia_method_channel.dart';
import 'package:sijia_page_router/sijia_page_router.dart';

/// 示例宿主只提供观测；所有路由操作都通过真实插件入口执行。
class RouteTestHost {
  static const String _tag = 'PageRouter';
  static const String _tag1 = 'SJRouteTest';

  RouteTestHost._(this.pageId, this.request, this.nativeRouting, this.autoRun, this.bootstrapError,
      {required this.platform, required this.instanceId, this.stressCycles = 30, this.startDelayMillis = 0, this.autoRunCase = ''});

  static const _channelName = 'sijia_page_router_example/host';
  static const _channel = MethodChannel(_channelName);
  static String? _androidInstanceId;
  static bool _diagnosticExtensionRegistered = false;
  static String? _entrypointPageId;
  final String pageId;
  final SJPageRouteRequest request;
  final bool nativeRouting;
  final bool autoRun;
  final String autoRunCase;
  final String? bootstrapError;
  final String platform;
  final String instanceId;
  final int stressCycles;
  final int startDelayMillis;
  bool get isAndroid => platform == 'android';
  bool get isOhos => platform == 'ohos';
  bool get isMacOS => platform.toLowerCase() == 'macos';
  String get nativePageName => isAndroid
      ? 'Android Activity'
      : isOhos
          ? '鸿蒙 Ability'
          : isMacOS
              ? 'AppKit'
              : 'UIKit';
  String? get isolateId => developer.Service.getIsolateId(Isolate.current);

  Future<void> recordVMService() async {
    try {
      final info = await developer.Service.getInfo().timeout(const Duration(seconds: 8));
      event('vm.service', {'serverUri': info.serverUri?.toString(), 'isolateId': isolateId});
    } catch (error) {
      event('vm.service', {'serverUri': null, 'isolateId': isolateId, 'error': '$error'});
    }
  }

  Future<void> _pendingRecords = Future<void>.value();
  final List<String> recordingErrors = [];
  int _sequence = 0;

  static Future<T?> _invoke<T>(String method, [Map<String, dynamic>? payload]) {
    // HarmonyOS Flutter builds do not always expose a dedicated
    // TargetPlatform value. All native example targets use sijia_invoke for
    // the host bridge, so use it for every non-web runtime.
    if (!kIsWeb) {
      return SJMethodChannel.invoke<T>(
        clazz: _channelName,
        method: method,
        arguments: {
          // JJFlutterViewController 用页面 ID 启动对应引擎。
          'pageId': _entrypointPageId ?? PlatformDispatcher.instance.defaultRouteName,
          if (_androidInstanceId != null) 'instanceId': _androidInstanceId,
          if (payload != null) 'payload': payload,
        },
      );
    }
    return _channel.invokeMethod<T>(method, payload);
  }

  static Future<Map<String, dynamic>?> _invokeMap(String method, [Map<String, dynamic>? payload]) async {
    return (await _invoke<Map<dynamic, dynamic>>(method, payload))?.cast<String, dynamic>();
  }

  static Future<RouteTestHost> bootstrap(List<String> entrypointArguments) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS && entrypointArguments.isNotEmpty) {
      _entrypointPageId = entrypointArguments.first;
    }
    try {
      final result = await _invokeMap('bootstrap').timeout(const Duration(seconds: 8));
      if (result == null || result['pageId'] is! String || (result['pageId'] as String).isEmpty || result['pageRouteRequest'] is! Map) {
        throw const FormatException('bootstrap 必须返回 pageId 和 pageRouteRequest');
      }
      final request = SJPageRouteRequest.fromJson(result['pageRouteRequest'] as Map);
      if (request.url.isEmpty) {
        throw const FormatException('原生 pageRouteRequest.url 为空');
      }
      final pageId = result['pageId'] as String;
      final host = RouteTestHost._(pageId, request, result['nativeRouting'] == true, result['autoRun'] == true, null,
          platform: result['platform'] as String? ?? defaultTargetPlatform.name,
          instanceId: result['instanceId'] as String? ?? pageId,
          autoRunCase: result['autoRunCase'] as String? ?? '',
          stressCycles: result['stressCycles'] is int ? (result['stressCycles'] as int).clamp(1, 60) : 30,
          startDelayMillis: result['startDelayMillis'] is int ? (result['startDelayMillis'] as int).clamp(0, 60000) : 0);
      if (host.isAndroid || host.isOhos) {
        _androidInstanceId = host.instanceId;
        _entrypointPageId = host.pageId;
      }
      host._registerDiagnosticExtension();
      return host;
    } on MissingPluginException catch (error) {
      // 没有示例宿主的平台仍能手工验证 Flutter 内部导航。
      return RouteTestHost._('standalone', SJPageRouteRequest(url: 'sijia://flutter/main'), false, false, error.toString(),
          platform: defaultTargetPlatform.name, instanceId: 'standalone');
    }
  }

  void setRunTestsHandler(Future<Map<String, dynamic>> Function() runTests) {
    if ((isAndroid || isOhos) && nativeRouting) {
      SJMethodChannelPlugin.setMethodCallHandler();
      SJMethodHandlers.addMethodHandler(_RunTestsHandler(_channelName, runTests));
    } else {
      _channel.setMethodCallHandler((call) => _handleRunTests(call.method, runTests));
    }
  }

  void _registerDiagnosticExtension() {
    if (!kDebugMode || !nativeRouting || !isOhos || _diagnosticExtensionRegistered) return;
    developer.registerExtension('ext.sijia.routeTest.diagnostic', (method, params) async {
      try {
        final result = await diagnostic(params['action'] ?? 'checkpoint');
        return developer.ServiceExtensionResponse.result(jsonEncode(result));
      } catch (error) {
        return developer.ServiceExtensionResponse.error(
          developer.ServiceExtensionResponse.extensionError,
          jsonEncode({'error': error.toString()}),
        );
      }
    });
    _diagnosticExtensionRegistered = true;
  }

  void event(String name, [Map<String, dynamic> details = const {}]) {
    final entry = <String, dynamic>{
      'sequence': ++_sequence,
      'time': DateTime.now().toIso8601String(),
      'engineId': pageId,
      'instanceId': instanceId,
      'event': name,
      ...details,
    };
    SJLog.i(jsonEncode(entry), null, tag: _tag, tag1: _tag1);
    if (nativeRouting) {
      if (name.startsWith('lifecycle.')) {
        // 在当前回调内发送观测记录，避免它还在 Dart 队列中等待时，销毁 ACK 已发出。
        // 生产 ACK 不等待测试日志；SJLog 控制台输出仍作为另一份交付证据。
        final record = _recordEvent(name, entry);
        _pendingRecords = _pendingRecords.then((_) => record);
      } else {
        _pendingRecords = _pendingRecords.then((_) => _recordEvent(name, entry));
      }
    }
  }

  Future<void> _recordEvent(String name, Map<String, dynamic> entry) async {
    try {
      await _invoke<void>('recordEvent', entry).timeout(const Duration(seconds: 8));
    } catch (error) {
      recordingErrors.add('$name: $error');
      SJLog.e('recordEvent failed: $error', null, tag: _tag, tag1: _tag1);
    }
  }

  Future<void> flush() => _pendingRecords;

  Future<Map<String, dynamic>> snapshot() async {
    if (!nativeRouting) {
      throw StateError('当前平台没有原生测试宿主，无法验证原生状态');
    }
    final result = await _invokeMap('snapshot').timeout(const Duration(seconds: 8));
    if (result == null || result['pages'] is! List || result['engineIds'] is! List || result['topId'] is! String) {
      throw FormatException('无效的原生 snapshot: $result');
    }
    return result;
  }

  Future<Map<String, dynamic>> diagnostic(String action, [Map<String, dynamic> arguments = const {}]) async {
    var method = 'diagnostic';
    var payload = <String, dynamic>{'action': action, ...arguments};
    if (isAndroid) {
      switch (action) {
        case 'collect':
          method = 'forceGc';
          break;
        case 'checkpoint':
          method = 'recordCheckpoint';
          break;
        case 'recreateTop':
          method = 'recreateCurrent';
          break;
        case 'fragmentHide':
        case 'fragmentShow':
        case 'fragmentDetach':
        case 'fragmentAttach':
          method = 'fragmentAction';
          payload = {...arguments, 'action': action.substring('fragment'.length).toLowerCase()};
          break;
      }
    }
    final timeout = isOhos && action == 'heapSnapshot' ? const Duration(minutes: 1) : const Duration(seconds: 8);
    final result = await _invokeMap(method, payload).timeout(timeout);
    if (result == null) {
      throw FormatException('diagnostic($action) 未返回诊断结果');
    }
    return result;
  }

  Future<void> finish(Map<String, dynamic> report) async {
    await flush();
    if (nativeRouting) {
      await _invoke<void>('finish', report).timeout(const Duration(seconds: 8));
    }
    SJLog.i('REPORT ${jsonEncode(report)}', null, tag: _tag, tag1: _tag1);
  }
}

class _RunTestsHandler extends SJMethodHandler {
  _RunTestsHandler(super.name, this.runTests);

  final Future<Map<String, dynamic>> Function() runTests;

  @override
  Future<Map<String, dynamic>> onMethodCall(String method, Map arguments) => _handleRunTests(method, runTests);
}

Future<Map<String, dynamic>> _handleRunTests(String method, Future<Map<String, dynamic>> Function() runTests) {
  if (method != 'runTests') {
    throw UnsupportedError('Unknown example host call: $method');
  }
  return runTests();
}
