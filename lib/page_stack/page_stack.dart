import 'package:sijia_base_kit/log/log.dart';
import 'package:sijia_page_router/sijia_page.dart';

/// Flutter 页面管理
class SJPageStack {
  /// Log
  static const String _tag = 'PageRouter';
  static const String _tag1 = 'FlutterPage/SJPageStack';

  // Page stack
  static final List<SJPageState> _stack = <SJPageState>[];

  /// Add
  static void add(SJPageState page) {
    _stack.add(page);
  }

  /// Remove
  static void remove(SJPageState page) {
    _stack.remove(page);
  }

  /// Top
  static SJPageState? top() {
    if (_stack.isNotEmpty) {
      return _stack.last;
    }
    return null;
  }

  /// Stack
  static List<SJPageState> stack() {
    final List<SJPageState> stack = <SJPageState>[];
    stack.addAll(_stack);
    return stack;
  }

  /// Page
  static T? getPage<T extends SJPage>(String pageId) {
    return getPageState<SJPageState<T>>(pageId)?.widget;
  }

  /// Page State
  static T? getPageState<T extends SJPageState>(String pageId) {
    if (pageId.isEmpty) {
      SJLog.e('getPageState(), pageId is empty', null, tag: _tag, tag1: _tag1);
      return null;
    }

    for (SJPageState pageState in _stack) {
      if (pageState.widget.pageId == pageId) {
        return pageState is T ? pageState : null;
      }
    }

    SJLog.e('getPageState($pageId) is null', null, tag: _tag, tag1: _tag1);
    return null;
  }
}
