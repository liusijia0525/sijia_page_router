import 'package:sijia_base_kit/sijia_base_kit.dart';
import 'package:sijia_page_router/page_route_request/page_route_options.dart';

export 'package:sijia_page_router/page_route_request/page_route_options.dart';

/// 跳转信息
class SJPageRouteRequest extends Object {
  SJPageRouteRequest({
    required this.url,
    this.body,
    this.fromPageId,
    this.fromFuncId,
  }) {
    options = SJPageRouteOptions();
  }

  /// From
  SJPageRouteRequest.fromJson(Map? json)
    : url = json?['url'] ?? '',
      body = json?['body'] ?? {},
      options = SJPageRouteOptions.fromJson(json?['options']),
      fromPageId = json?['fromPageId'],
      fromFuncId = json?['fromFuncId'];

  /// Open info
  final String url;
  final Map? body;
  late final SJPageRouteOptions options;

  /// Open callback
  String? fromPageId;
  String? fromFuncId;
  Function(String name, Map? info)? onResult;

  /// 私有
  String? _urlHead;
  String? _urlHostPath;
  Map? _urlQuery;
  Map? _allQuery;

  /// To map
  Map<String, dynamic> toJson() {
    final Map<String, dynamic> map = {};
    map['url'] = url;
    map['body'] = body ?? {};
    map['options'] = options.toJson();
    map['fromPageId'] = fromPageId ?? '';
    map['fromFuncId'] = fromFuncId ?? '';
    return map;
  }

  /// 是否是：Flutter
  bool isFlutter() {
    try {
      if (Uri.parse(url).host == 'flutter') {
        return true;
      }
    } catch (_) {
      SJLog.e('isFlutter() exception', {'url': url}, tag: 'PageRouter', tag1: 'SJPageRouteRequest', tag2: 'Flutter');
    }
    return false;
  }

  /// URL 问号前部分
  String getUrlHead() {
    if (_urlHead == null) {
      _urlHead = url;
      if (url.contains('?')) {
        _urlHead = url.substring(0, url.indexOf('?'));
      }
    }
    return _urlHead ?? '';
  }

  /// URL host+path
  String getUrlHostPath() {
    if (_urlHostPath == null) {
      var uri = Uri.parse(url);
      _urlHostPath = Uri.decodeFull(uri.host) + Uri.decodeFull(uri.path);
    }
    return _urlHostPath ?? '';
  }

  /// URL query
  Map getUrlQuery() {
    if (_urlQuery == null) {
      var uri = Uri.parse(url);
      if (uri.hasQuery) {
        _urlQuery = uri.queryParameters;
      }
      _urlQuery ??= {};
    }
    return _urlQuery!;
  }

  /// All query
  Map getAllQuery() {
    if (_allQuery == null) {
      _allQuery = {};
      _allQuery!.addAll(getUrlQuery());
      _allQuery!.addAll(body ?? {});
    }
    return _allQuery!;
  }

  /// String
  String? getString(String key) {
    String? value = body?.getString(key);
    value ??= getUrlQuery().getString(key);
    return value;
  }

  /// Bool
  bool? getBool(String? key) {
    bool? value = body?.getBool(key);
    value ??= getUrlQuery().getBool(key);
    return value;
  }

  /// Int
  int? getInt(String? key) {
    int? value = body?.getInt(key);
    value ??= getUrlQuery().getInt(key);
    return value;
  }

  /// Double
  double? getDouble(String? key) {
    double? value = body?.getDouble(key);
    value ??= getUrlQuery().getDouble(key);
    return value;
  }

  /// Map
  Map? getMap(String? key) {
    dynamic value = body?[key];
    if (value != null) {
      if (value is Map) {
        return value;
      }
    }
    value ??= getUrlQuery()[key];
    if (value != null) {
      if (value is Map) {
        return value;
      }
    }
    return null;
  }

  /// List
  List? getList(String? key) {
    dynamic value = body?[key];
    if (value != null) {
      if (value is List) {
        return value;
      }
    }
    value ??= getUrlQuery()[key];
    if (value != null) {
      if (value is List) {
        return value;
      }
    }
    return null;
  }
}
