import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:sijia_base_kit/utils/uuid/unique_key.dart';
import 'package:sijia_page_router/sijia_page_router.dart';
import 'package:sijia_page_router_example/base/base_page/base_page.dart';
import 'package:sijia_page_router_example/base/base_page/common_page.dart';
import 'package:sijia_page_router_example/base/page_router/page_router_interface.dart';

typedef BasePageBuilder = Widget Function(
  BuildContext context,
  String pageId,
  String pageName,
);

typedef AnimatedBasePageBuilder = Widget Function(
  BuildContext context,
  String pageId,
  String pageName,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
);

// ignore: non_constant_identifier_names
final PageRouter = _PageRouterImpl();

/// 统一导航入口，替代散落的 `Navigator.push()` / `Get.to` / `Get.back` / `Get.toNamed` 等调用。
class _PageRouterImpl extends PageRouterInterface {
  final String kPageIdKey = '__BasePage_pageId__';
  final String kPageNameKey = '__BasePage_pageName__';
  final String kPageOpenModeKey = '__BasePage_pageOpenMode__';

  /// 保存系统侧滑成功后补充的返回值，供 GetX 路由的调用方读取。
  final String _pageResultKey = '__BasePage_pageResult__';

  /// 在 PopScope 确认返回成功后记录结果，不再次执行 pop，避免误退上一页。
  void setPageResult(BuildContext context, Object? result) {
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is Map) {
      arguments[_pageResultKey] = result;
    }
  }

  /// 显式返回值优先；系统侧滑未携带结果时，使用页面补充的值并清理记录。
  T? _resolvePageResult<T>(T? result, Map<String, dynamic> arguments) {
    final pageResult = arguments.remove(_pageResultKey);
    return result ?? pageResult as T?;
  }

  // ---------------------------------------------------------------------------
  // System Navigator 路由
  // ---------------------------------------------------------------------------

  void exitApp() {
    if (Platform.isAndroid) {
      SystemNavigator.pop();
    } else {
      exit(0);
    }
  }

  // ---------------------------------------------------------------------------
  // Flutter Navigator 原生路由
  // ---------------------------------------------------------------------------

  Future<T?> push<T extends Object?>(
    BuildContext context,
    Route<T> route, {
    bool rootNavigator = false,
  }) {
    return Navigator.of(context, rootNavigator: rootNavigator).push<T>(route);
  }

  Future<T?> pushReplacement<T extends Object?, TO extends Object?>(
    BuildContext context,
    Route<T> newRoute, {
    bool rootNavigator = false,
    TO? result,
  }) {
    return Navigator.of(context, rootNavigator: rootNavigator).pushReplacement<T, TO>(newRoute, result: result);
  }

  Future<T?> pushAndRemoveUntil<T extends Object?>(
    BuildContext context,
    Route<T> newRoute,
    RoutePredicate predicate,
  ) {
    return Navigator.pushAndRemoveUntil<T>(context, newRoute, predicate);
  }

  Future<T?> pushNamed<T extends Object?>(
    BuildContext context, {
    String? pageId,
    required String routeName,
    bool rootNavigator = false,
    Map<String, dynamic>? arguments,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {kPageIdKey: pageId, kPageNameKey: routeName};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    return Navigator.of(context, rootNavigator: rootNavigator).pushNamed<T>(routeName, arguments: argumentsMap);
  }

  Future<T?> pushReplacementNamed<T extends Object?, TO extends Object?>(
    BuildContext context, {
    String? pageId,
    required String routeName,
    bool rootNavigator = false,
    Map<String, dynamic>? arguments,
    TO? result,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {kPageIdKey: pageId, kPageNameKey: routeName};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    return Navigator.of(context, rootNavigator: rootNavigator).pushReplacementNamed<T, TO>(routeName, arguments: argumentsMap, result: result);
  }

  Future<T?> pushNamedAndRemoveUntil<T extends Object?>(
    BuildContext context,
    String newRouteName,
    RoutePredicate predicate, {
    bool rootNavigator = false,
    Map<String, dynamic>? arguments,
  }) {
    final String pageId = SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {kPageIdKey: pageId, kPageNameKey: newRouteName};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    return Navigator.of(context, rootNavigator: rootNavigator).pushNamedAndRemoveUntil<T>(newRouteName, predicate, arguments: argumentsMap);
  }

  Future<T?> popAndPushNamed<T extends Object?, TO extends Object?>(
    BuildContext context, {
    String? pageId,
    required String routeName,
    bool rootNavigator = false,
    Map<String, dynamic>? arguments,
    TO? result,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {kPageIdKey: pageId, kPageNameKey: routeName};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    return Navigator.of(context, rootNavigator: rootNavigator).popAndPushNamed<T, TO>(routeName, arguments: argumentsMap, result: result);
  }

  void pop<T extends Object?>(BuildContext context, {bool rootNavigator = false, T? result}) {
    Navigator.of(context, rootNavigator: rootNavigator).pop<T>(result);
  }

  void popUntil(BuildContext context, RoutePredicate predicate, {bool rootNavigator = false}) {
    Navigator.of(context, rootNavigator: rootNavigator).popUntil(predicate);
  }

  bool canPop(BuildContext context, {bool rootNavigator = false}) {
    return Navigator.of(context, rootNavigator: rootNavigator).canPop();
  }

  Future<bool> maybePop<T extends Object?>(BuildContext context, {bool rootNavigator = false, T? result}) {
    return Navigator.of(context, rootNavigator: rootNavigator).maybePop<T>(result);
  }

  void removeRoute<T extends Object?>(BuildContext context, Route<T> route, {bool rootNavigator = false, T? result}) {
    return Navigator.of(context, rootNavigator: rootNavigator).removeRoute<T>(route, result);
  }

  void removeRouteBelow<T extends Object?>(BuildContext context, Route<T> anchorRoute, {bool rootNavigator = false, T? result}) {
    return Navigator.of(context, rootNavigator: rootNavigator).removeRouteBelow<T>(anchorRoute, result);
  }

  void replace<T extends Object?>(
    BuildContext context, {
    bool rootNavigator = false,
    required Route<dynamic> oldRoute,
    required Route<T> newRoute,
  }) {
    return Navigator.of(context, rootNavigator: rootNavigator).replace<T>(oldRoute: oldRoute, newRoute: newRoute);
  }

  void replaceRouteBelow<T extends Object?>(
    BuildContext context, {
    bool rootNavigator = false,
    required Route<dynamic> anchorRoute,
    required Route<T> newRoute,
  }) {
    return Navigator.of(context, rootNavigator: rootNavigator).replaceRouteBelow<T>(anchorRoute: anchorRoute, newRoute: newRoute);
  }

  String restorablePush<T extends Object?>(
    BuildContext context,
    RestorableRouteBuilder<T> routeBuilder, {
    bool rootNavigator = false,
    Map<String, dynamic>? arguments,
  }) {
    final String pageId = SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {kPageIdKey: pageId};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    return Navigator.of(context, rootNavigator: rootNavigator).restorablePush(
      routeBuilder,
      arguments: argumentsMap,
    );
  }

  String restorablePushReplacement<T extends Object?, TO extends Object?>(
    BuildContext context,
    RestorableRouteBuilder<T> routeBuilder, {
    bool rootNavigator = false,
    Map<String, dynamic>? arguments,
    TO? result,
  }) {
    final String pageId = SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {kPageIdKey: pageId};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    return Navigator.of(context, rootNavigator: rootNavigator).restorablePushReplacement<T, TO>(
      routeBuilder,
      result: result,
      arguments: argumentsMap,
    );
  }

  String restorablePushAndRemoveUntil<T extends Object?>(
    BuildContext context,
    RestorableRouteBuilder<T> newRouteBuilder,
    RoutePredicate predicate, {
    bool rootNavigator = false,
    Map<String, dynamic>? arguments,
  }) {
    final String pageId = SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {kPageIdKey: pageId};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    return Navigator.of(context, rootNavigator: rootNavigator).restorablePushAndRemoveUntil<T>(
      newRouteBuilder,
      predicate,
      arguments: argumentsMap,
    );
  }

  String restorableReplace<T extends Object?>(
    BuildContext context, {
    required Route<dynamic> oldRoute,
    required RestorableRouteBuilder<T> newRouteBuilder,
    bool rootNavigator = false,
    Map<String, dynamic>? arguments,
  }) {
    final String pageId = SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {kPageIdKey: pageId};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    return Navigator.of(context, rootNavigator: rootNavigator).restorableReplace<T>(
      oldRoute: oldRoute,
      newRouteBuilder: newRouteBuilder,
      arguments: argumentsMap,
    );
  }

  String restorableReplaceRouteBelow<T extends Object?>(
    BuildContext context, {
    required Route<dynamic> anchorRoute,
    required RestorableRouteBuilder<T> newRouteBuilder,
    bool rootNavigator = false,
    Map<String, dynamic>? arguments,
  }) {
    final String pageId = SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {kPageIdKey: pageId};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    return Navigator.of(context, rootNavigator: rootNavigator).restorableReplaceRouteBelow<T>(
      anchorRoute: anchorRoute,
      newRouteBuilder: newRouteBuilder,
      arguments: argumentsMap,
    );
  }

  // ---------------------------------------------------------------------------
  // GetX 路由
  // ---------------------------------------------------------------------------

  /// Returns true if a Snackbar, Dialog or BottomSheet is currently OPEN
  bool get isOverlaysOpen => Get.isOverlaysOpen;

  /// Returns true if there is no Snackbar, Dialog or BottomSheet open
  bool get isOverlaysClosed => Get.isOverlaysClosed;

  /// Pop the current page, snackbar, dialog or bottomsheet
  void back<T>({T? result, bool closeOverlays = false, bool canPop = true}) {
    Get.back<T>(result: result, closeOverlays: closeOverlays, canPop: canPop);
  }

  /// Calls pop several times in the stack until [predicate] returns true
  void until(RoutePredicate predicate, {int? id}) {
    Get.until(predicate, id: id);
  }

  /// 路由 push，页面必须继承 [BasePage]
  Future<T?>? to<T>(
    BasePage Function(String pageId, String pageName) page, {
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    bool preventDuplicates = true,
    Duration? duration,
    Transition? transition,
    Curve? curve,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final String pageName = routeName;
    final Map<String, dynamic> args = {kPageIdKey: pageId, kPageNameKey: pageName};
    if (arguments != null) {
      args.addAll(arguments);
    }
    args[BasePage.kPageEnterAt] = DateTime.now().millisecondsSinceEpoch;
    return Get.to<T>(
      () => page(pageId!, pageName),
      routeName: routeName,
      arguments: args,
      preventDuplicates: preventDuplicates,
      duration: duration,
      transition: transition,
      curve: curve,
    )?.then((result) => _resolvePageResult(result, args));
  }

  Future<T?>? toPage<T>(
    BasePage page, {
    Map<String, dynamic>? arguments,
    bool preventDuplicates = true,
    Duration? duration,
    Transition? transition,
    Curve? curve,
  }) {
    final Map<String, dynamic> args = {kPageIdKey: page.pageId, kPageNameKey: page.normalizedPageName};
    if (arguments != null) {
      args.addAll(arguments);
    }
    page.pageReady.pageEnterAt = DateTime.now().millisecondsSinceEpoch;
    return Get.to<T>(
      page,
      routeName: page.normalizedPageName,
      arguments: args,
      preventDuplicates: preventDuplicates,
      duration: duration,
      transition: transition,
      curve: curve,
    )?.then((result) => _resolvePageResult(result, args));
  }

  /// 路由 replace，页面必须继承 [BasePage]
  Future<T?>? off<T>(
    BasePage Function(String pageId, String pageName) page, {
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    bool preventDuplicates = true,
    Duration? duration,
    Transition? transition,
    Curve? curve,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final String pageName = routeName;
    final Map<String, dynamic> args = {kPageIdKey: pageId, kPageNameKey: pageName};
    if (arguments != null) {
      args.addAll(arguments);
    }
    args[BasePage.kPageEnterAt] = DateTime.now().millisecondsSinceEpoch;
    return Get.off<T>(
      () => page(pageId!, pageName),
      routeName: routeName,
      arguments: args,
      preventDuplicates: preventDuplicates,
      duration: duration,
      transition: transition,
      curve: curve,
    )?.then((result) => _resolvePageResult(result, args));
  }

  Future<T?>? offPage<T>(
    BasePage page, {
    Map<String, dynamic>? arguments,
    bool preventDuplicates = true,
    Duration? duration,
    Transition? transition,
    Curve? curve,
  }) {
    final Map<String, dynamic> args = {kPageIdKey: page.pageId, kPageNameKey: page.normalizedPageName};
    if (arguments != null) {
      args.addAll(arguments);
    }
    page.pageReady.pageEnterAt = DateTime.now().millisecondsSinceEpoch;
    return Get.off<T>(
      page,
      routeName: page.normalizedPageName,
      arguments: args,
      preventDuplicates: preventDuplicates,
      duration: duration,
      transition: transition,
      curve: curve,
    )?.then((result) => _resolvePageResult(result, args));
  }

  /// 路由 offAll，页面必须继承 [BasePage]
  Future<T?>? offAll<T>(
    BasePage Function(String pageId, String pageName) page, {
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    Duration? duration,
    Transition? transition,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final String pageName = routeName;
    final Map<String, dynamic> args = {kPageIdKey: pageId, kPageNameKey: pageName};
    if (arguments != null) {
      args.addAll(arguments);
    }
    args[BasePage.kPageEnterAt] = DateTime.now().millisecondsSinceEpoch;
    return Get.offAll<T>(
      () => page(pageId!, pageName),
      routeName: routeName,
      arguments: args,
      duration: duration,
      transition: transition,
    )?.then((result) => _resolvePageResult(result, args));
  }

  Future<T?>? offAllPage<T>(
    BasePage page, {
    Map<String, dynamic>? arguments,
    Duration? duration,
    Transition? transition,
  }) {
    final Map<String, dynamic> args = {kPageIdKey: page.pageId, kPageNameKey: page.normalizedPageName};
    if (arguments != null) {
      args.addAll(arguments);
    }
    page.pageReady.pageEnterAt = DateTime.now().millisecondsSinceEpoch;
    return Get.offAll<T>(
      page,
      routeName: page.normalizedPageName,
      arguments: args,
      duration: duration,
      transition: transition,
    )?.then((result) => _resolvePageResult(result, args));
  }

  /// 命名路由 push（路由须在 [GetXRouter.getPages] 注册）。
  Future<T?>? toNamed<T>({
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    Map<String, String>? parameters,
    bool preventDuplicates = true,
  }) {
    final Map<String, dynamic> argumentsMap = {};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    final Map<String, String> parametersMap = {};
    if (parameters != null) {
      parametersMap.addAll(parameters);
    }
    if (routeName.contains('?')) {
      final uri = Uri.parse(routeName);
      final queryParameters = uri.queryParameters;
      if (queryParameters.isNotEmpty) {
        parametersMap.addAll(queryParameters);
      }
      routeName = routeName.split('?')[0];
    }
    pageId ??= SJUniqueKey.uuid();
    argumentsMap[kPageIdKey] = pageId;
    final String pageName = routeName;
    argumentsMap[kPageNameKey] = pageName;
    argumentsMap[BasePage.kPageEnterAt] = DateTime.now().millisecondsSinceEpoch;
    return Get.toNamed<T>(
      pageName,
      arguments: argumentsMap,
      parameters: parametersMap,
      preventDuplicates: preventDuplicates,
    )?.then((result) => _resolvePageResult(result, argumentsMap));
  }

  Future<T?>? offNamed<T>({
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    Map<String, String>? parameters,
    bool preventDuplicates = true,
  }) {
    final Map<String, dynamic> argumentsMap = {};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    final Map<String, String> parametersMap = {};
    if (parameters != null) {
      parametersMap.addAll(parameters);
    }
    if (routeName.contains('?')) {
      final uri = Uri.parse(routeName);
      final queryParameters = uri.queryParameters;
      if (queryParameters.isNotEmpty) {
        parametersMap.addAll(queryParameters);
      }
      routeName = routeName.split('?')[0];
    }
    pageId ??= SJUniqueKey.uuid();
    argumentsMap[kPageIdKey] = pageId;
    final String pageName = routeName;
    argumentsMap[kPageNameKey] = pageName;
    argumentsMap[BasePage.kPageEnterAt] = DateTime.now().millisecondsSinceEpoch;
    return Get.offNamed<T>(
      pageName,
      arguments: argumentsMap,
      parameters: parametersMap,
      preventDuplicates: preventDuplicates,
    )?.then((result) => _resolvePageResult(result, argumentsMap));
  }

  Future<T?>? offAndToNamed<T>({
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    Map<String, String>? parameters,
    int? id,
    dynamic result,
  }) {
    final Map<String, dynamic> argumentsMap = {};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    final Map<String, String> parametersMap = {};
    if (parameters != null) {
      parametersMap.addAll(parameters);
    }
    if (routeName.contains('?')) {
      final uri = Uri.parse(routeName);
      final queryParameters = uri.queryParameters;
      if (queryParameters.isNotEmpty) {
        parametersMap.addAll(queryParameters);
      }
      routeName = routeName.split('?')[0];
    }
    pageId ??= SJUniqueKey.uuid();
    argumentsMap[kPageIdKey] = pageId;
    final String pageName = routeName;
    argumentsMap[kPageNameKey] = pageName;
    argumentsMap[BasePage.kPageEnterAt] = DateTime.now().millisecondsSinceEpoch;
    return Get.offAndToNamed<T>(
      pageName,
      id: id,
      arguments: argumentsMap,
      parameters: parametersMap,
      result: result,
    )?.then((result) => _resolvePageResult(result, argumentsMap));
  }

  Future<T?>? offNamedUntil<T>(
    RoutePredicate predicate, {
    String? pageId,
    required String routeName,
    int? id,
    Map<String, dynamic>? arguments,
    Map<String, String>? parameters,
  }) {
    final Map<String, dynamic> argumentsMap = {};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    final Map<String, String> parametersMap = {};
    if (parameters != null) {
      parametersMap.addAll(parameters);
    }
    pageId ??= SJUniqueKey.uuid();
    argumentsMap[kPageIdKey] = pageId;
    argumentsMap[kPageNameKey] = routeName;
    argumentsMap[BasePage.kPageEnterAt] = DateTime.now().millisecondsSinceEpoch;
    return Get.offNamedUntil<T>(
      routeName,
      predicate,
      id: id,
      arguments: argumentsMap,
      parameters: parametersMap,
    )?.then((result) => _resolvePageResult(result, argumentsMap));
  }

  Future<T?>? offAllNamed<T>({
    String? pageId,
    required String routeName,
    RoutePredicate? predicate,
    int? id,
    Map<String, dynamic>? arguments,
    Map<String, String>? parameters,
  }) {
    final Map<String, dynamic> argumentsMap = {};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    final Map<String, String> parametersMap = {};
    if (parameters != null) {
      parametersMap.addAll(parameters);
    }
    pageId ??= SJUniqueKey.uuid();
    argumentsMap[kPageIdKey] = pageId;
    argumentsMap[kPageNameKey] = routeName;
    argumentsMap[BasePage.kPageEnterAt] = DateTime.now().millisecondsSinceEpoch;
    return Get.offAllNamed<T>(
      routeName,
      predicate: predicate,
      id: id,
      arguments: argumentsMap,
      parameters: parametersMap,
    )?.then((result) => _resolvePageResult(result, argumentsMap));
  }

  // ---------------------------------------------------------------------------
  // Flutter 原生弹窗
  // ---------------------------------------------------------------------------

  PersistentBottomSheetController pushBottomSheet({
    required BuildContext context,
    required WidgetBuilder builder,
    Color? backgroundColor,
    double? elevation,
    ShapeBorder? shape,
    Clip? clipBehavior,
    BoxConstraints? constraints,
    bool? enableDrag,
    bool? showDragHandle,
    AnimationController? transitionAnimationController,
    AnimationStyle? sheetAnimationStyle,
  }) {
    return showBottomSheet(
      context: context,
      builder: builder,
      backgroundColor: backgroundColor,
      elevation: elevation,
      shape: shape,
      clipBehavior: clipBehavior,
      constraints: constraints,
      enableDrag: enableDrag,
      showDragHandle: showDragHandle,
      transitionAnimationController: transitionAnimationController,
      sheetAnimationStyle: sheetAnimationStyle,
    );
  }

  Future<T?> pushModalBottomSheet<T>({
    required BuildContext context,
    required BasePageBuilder builder,
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    Color? backgroundColor,
    String? barrierLabel,
    double? elevation,
    ShapeBorder? shape,
    Clip? clipBehavior,
    BoxConstraints? constraints,
    Color? barrierColor,
    bool isScrollControlled = false,
    double scrollControlDisabledMaxHeightRatio = 9.0 / 16.0,
    bool useRootNavigator = false,
    bool isDismissible = true,
    bool enableDrag = true,
    bool? showDragHandle,
    bool useSafeArea = false,
    AnimationController? transitionAnimationController,
    Offset? anchorPoint,
    AnimationStyle? sheetAnimationStyle,
    bool? requestFocus,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {PageRouter.kPageIdKey: pageId, PageRouter.kPageNameKey: routeName};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    final RouteSettings routeSettings = RouteSettings(name: routeName, arguments: argumentsMap);
    return showModalBottomSheet(
      context: context,
      builder: (context) => CommonPage(
        pageId: pageId!,
        pageRouteRequest: SJPageRouteRequest(
          url: routeName,
          body: argumentsMap,
        ),
        child: builder(context, pageId, routeName),
      ),
      backgroundColor: backgroundColor,
      barrierLabel: barrierLabel,
      elevation: elevation,
      shape: shape,
      clipBehavior: clipBehavior,
      constraints: constraints,
      barrierColor: barrierColor,
      isScrollControlled: isScrollControlled,
      scrollControlDisabledMaxHeightRatio: scrollControlDisabledMaxHeightRatio,
      useRootNavigator: useRootNavigator,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      showDragHandle: showDragHandle,
      useSafeArea: useSafeArea,
      routeSettings: routeSettings,
      transitionAnimationController: transitionAnimationController,
      anchorPoint: anchorPoint,
      sheetAnimationStyle: sheetAnimationStyle,
      requestFocus: requestFocus,
    );
  }

  Future<T?> pushDialog<T>({
    required BuildContext context,
    required BasePageBuilder builder,
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    bool barrierDismissible = true,
    Color? barrierColor,
    String? barrierLabel,
    bool useSafeArea = true,
    bool useRootNavigator = true,
    Offset? anchorPoint,
    TraversalEdgeBehavior? traversalEdgeBehavior,
    bool fullscreenDialog = false,
    bool? requestFocus,
    AnimationStyle? animationStyle,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {PageRouter.kPageIdKey: pageId, PageRouter.kPageNameKey: routeName};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    final RouteSettings routeSettings = RouteSettings(name: routeName, arguments: argumentsMap);
    return showDialog(
      context: context,
      builder: (context) => CommonPage(
        pageId: pageId!,
        pageRouteRequest: SJPageRouteRequest(
          url: routeName,
          body: argumentsMap,
        ),
        child: builder(context, pageId, routeName),
      ),
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      barrierLabel: barrierLabel,
      useSafeArea: useSafeArea,
      useRootNavigator: useRootNavigator,
      routeSettings: routeSettings,
      anchorPoint: anchorPoint,
      traversalEdgeBehavior: traversalEdgeBehavior,
      fullscreenDialog: fullscreenDialog,
      requestFocus: requestFocus,
      animationStyle: animationStyle,
    );
  }

  Future<T?> pushCupertinoDialog<T>({
    required BuildContext context,
    required BasePageBuilder builder,
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    String? barrierLabel,
    Color? barrierColor,
    bool useRootNavigator = true,
    bool barrierDismissible = false,
    Offset? anchorPoint,
    bool? requestFocus,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {PageRouter.kPageIdKey: pageId, PageRouter.kPageNameKey: routeName};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    final RouteSettings routeSettings = RouteSettings(name: routeName, arguments: argumentsMap);
    return showCupertinoDialog(
      context: context,
      builder: (context) => CommonPage(
        pageId: pageId!,
        pageRouteRequest: SJPageRouteRequest(
          url: routeName,
          body: argumentsMap,
        ),
        child: builder(context, pageId, routeName),
      ),
      barrierLabel: barrierLabel,
      barrierColor: barrierColor,
      useRootNavigator: useRootNavigator,
      barrierDismissible: barrierDismissible,
      routeSettings: routeSettings,
      anchorPoint: anchorPoint,
      requestFocus: requestFocus,
    );
  }

  Future<T?> pushGeneralDialog<T extends Object?>({
    required BuildContext context,
    required AnimatedBasePageBuilder pageBuilder,
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    bool barrierDismissible = false,
    String? barrierLabel,
    Color barrierColor = const Color(0x80000000),
    Duration transitionDuration = const Duration(milliseconds: 200),
    RouteTransitionsBuilder? transitionBuilder,
    bool useRootNavigator = true,
    bool fullscreenDialog = false,
    Offset? anchorPoint,
    bool? requestFocus,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {PageRouter.kPageIdKey: pageId, PageRouter.kPageNameKey: routeName};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    final RouteSettings routeSettings = RouteSettings(name: routeName, arguments: argumentsMap);
    return showGeneralDialog(
      context: context,
      pageBuilder: (context, animation, secondaryAnimation) => CommonPage(
        pageId: pageId!,
        pageRouteRequest: SJPageRouteRequest(
          url: routeName,
          body: argumentsMap,
        ),
        child: pageBuilder(context, pageId, routeName, animation, secondaryAnimation),
      ),
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel,
      barrierColor: barrierColor,
      transitionDuration: transitionDuration,
      transitionBuilder: transitionBuilder,
      useRootNavigator: useRootNavigator,
      fullscreenDialog: fullscreenDialog,
      routeSettings: routeSettings,
      anchorPoint: anchorPoint,
      requestFocus: requestFocus,
    );
  }

  // ---------------------------------------------------------------------------
  // GetX 弹窗
  // ---------------------------------------------------------------------------

  /// 显示底部弹框；关闭回调接收返回值，未返回内容时为 null。
  void simpleBottomSheet(
    Widget child, {
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.center,
    double radius = 8,
    bool persistent = false,
    bool isDismissible = true,
    bool enableDrag = true,
    bool isScrollControlled = true,
    Function? callBack,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {PageRouter.kPageIdKey: pageId, PageRouter.kPageNameKey: routeName};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    Get.bottomSheet(
      CommonPage(
        pageId: pageId,
        pageRouteRequest: SJPageRouteRequest(
          url: routeName,
          body: argumentsMap,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: crossAxisAlignment,
          children: [child],
        ),
      ),
      // 路由设置
      settings: RouteSettings(name: routeName, arguments: argumentsMap),
      // 是否使用根 Navigator
      useRootNavigator: true,
      // true 更像 Scaffold 的 persistent bottom sheet；false 更像 modal bottom sheet
      persistent: persistent,
      // 点击遮罩是否关闭
      isDismissible: isDismissible,
      // 是否允许下拉关闭
      enableDrag: enableDrag,
      // 是否允许高度由内容/滚动控制。需要全屏或接近全屏 bottom sheet 时通常设 true。
      isScrollControlled: isScrollControlled,
      // 顶部圆角
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
      ),
    ).then((value) {
      if (callBack != null) {
        callBack(value);
      }
    });
  }

  Future<T?> bottomSheet<T>(
    Widget child, {
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    Color? backgroundColor,
    double? elevation,
    bool persistent = true,
    ShapeBorder? shape,
    Clip? clipBehavior,
    Color? barrierColor,
    bool? ignoreSafeArea,
    bool isScrollControlled = false,
    bool useRootNavigator = false,
    bool isDismissible = true,
    bool enableDrag = true,
    Duration? enterBottomSheetDuration,
    Duration? exitBottomSheetDuration,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {PageRouter.kPageIdKey: pageId, PageRouter.kPageNameKey: routeName};
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    return Get.bottomSheet<T>(
      CommonPage(
        pageId: pageId,
        pageRouteRequest: SJPageRouteRequest(
          url: routeName,
          body: argumentsMap,
        ),
        child: child,
      ),
      settings: RouteSettings(name: routeName, arguments: argumentsMap),
      backgroundColor: backgroundColor,
      elevation: elevation,
      persistent: persistent,
      shape: shape,
      clipBehavior: clipBehavior,
      barrierColor: barrierColor,
      ignoreSafeArea: ignoreSafeArea,
      isScrollControlled: isScrollControlled,
      useRootNavigator: useRootNavigator,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      enterBottomSheetDuration: enterBottomSheetDuration,
      exitBottomSheetDuration: exitBottomSheetDuration,
    );
  }

  void simpleDialog(
    Widget child, {
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    double margin = 50,
    bool barrierDismissible = false,
    Function? callBack,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {};
    argumentsMap[PageRouter.kPageIdKey] = pageId;
    argumentsMap[PageRouter.kPageNameKey] = routeName;
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    Get.dialog(
      CommonPage(
        pageId: pageId,
        pageRouteRequest: SJPageRouteRequest(
          url: routeName,
          body: argumentsMap,
        ),
        child: Column(
          //居中  并且是最小布局  可以点击遮罩层
          mainAxisSize: MainAxisSize.min,
          //Material外面可以使用组件 不能有样式
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Material(
              color: Colors.transparent,
              child: Center(
                child: Container(
                  margin: EdgeInsets.symmetric(horizontal: margin),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: Colors.white),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    mainAxisSize: MainAxisSize.min,
                    children: [child],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      name: null,
      arguments: null,
      routeSettings: RouteSettings(name: routeName, arguments: argumentsMap),
      barrierDismissible: barrierDismissible, //是否可以通过空白点击
      barrierColor: Colors.black54.withOpacity(0.3),
    ).then(
      (value) {
        if (callBack != null) {
          callBack(value);
        }
      },
    );
  }

  Future<T?> dialog<T>(
    Widget widget, {
    String? pageId,
    required String routeName,
    Map<String, dynamic>? arguments,
    bool barrierDismissible = true,
    Color? barrierColor,
    bool useSafeArea = true,
    GlobalKey<NavigatorState>? navigatorKey,
    Duration? transitionDuration,
    Curve? transitionCurve,
  }) {
    pageId ??= SJUniqueKey.uuid();
    final Map<String, dynamic> argumentsMap = {};
    argumentsMap[PageRouter.kPageIdKey] = pageId;
    argumentsMap[PageRouter.kPageNameKey] = routeName;
    if (arguments != null) {
      argumentsMap.addAll(arguments);
    }
    return Get.dialog<T>(
      CommonPage(
        pageId: pageId,
        pageRouteRequest: SJPageRouteRequest(
          url: routeName,
          body: argumentsMap,
        ),
        child: widget,
      ),
      name: null,
      arguments: null,
      routeSettings: RouteSettings(name: routeName, arguments: argumentsMap),
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      useSafeArea: useSafeArea,
      navigatorKey: navigatorKey,
      transitionDuration: transitionDuration,
      transitionCurve: transitionCurve,
    );
  }

  // ---------------------------------------------------------------------------
  // SJPageRouter
  // ---------------------------------------------------------------------------

  void open(SJPageRouteRequest pageRouteRequest) {
    SJPageRouter.open(pageRouteRequest);
  }

  void sendPageRouteRespond({required SJPageRouteRequest pageRouteRequest, required String name, required Map info}) {
    SJPageRouter.sendPageRouteRespond(pageRouteRequest: pageRouteRequest, name: name, info: info);
  }
}
