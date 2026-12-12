import 'package:sijia_base_kit/sijia_base_kit.dart';

/// Open 配置
class SJPageRouteOptions extends Object {
  SJPageRouteOptions({
    this.openStyle = OpenStyle.push,
    this.pageBgClear = false,
    this.pageBgColor = '',
    this.darkStatusBar = true,
    this.hideStatusBar = false,
    this.hideBottomBar = true,
    this.hasOpenAnimation = true,
  });

  /// 页面打开方式，默认：Push
  OpenStyle openStyle = OpenStyle.push;

  /// 页面背景透明，默认：false，不透明
  bool pageBgClear = false;

  /// 页面背景颜色，默认：null
  String pageBgColor = '';

  /// 黑色状态栏，默认：true
  bool darkStatusBar = true;

  /// 隐藏状态栏，默认：false
  bool hideStatusBar = false;

  /// 隐藏底部TabBar，默认：true
  bool hideBottomBar = true;

  /// 是否有打开动画，默认：true
  bool hasOpenAnimation = true;

  /// From map
  SJPageRouteOptions.fromJson(Map? json) {
    // Check
    if (json == null) {
      return;
    }

    // OpenStyle
    switch (json['openStyle']) {
      case 'Push':
        openStyle = OpenStyle.push;
        break;
      case 'Present':
        openStyle = OpenStyle.present;
        break;
      case 'PresentFullScreen':
        openStyle = OpenStyle.presentFullScreen;
        break;
      case 'Dialog':
        openStyle = OpenStyle.dialog;
        break;
    }

    // 页面背景透明，默认：false，不透明
    pageBgClear = json.getBool('pageBgClear') ?? false;

    // 页面背景颜色，默认：null
    pageBgColor = json.getString('pageBgColor') ?? '';

    // 黑色状态栏，默认：YES
    darkStatusBar = json.getBool('darkStatusBar') ?? true;

    // 隐藏状态栏，默认：false
    hideStatusBar = json.getBool('hideStatusBar') ?? false;

    // 隐藏底部TabBar，默认：YES
    hideBottomBar = json.getBool('hideBottomBar') ?? true;

    // 是否有打开动画，默认：YES
    hasOpenAnimation = json.getBool('hasOpenAnimation') ?? true;
  }

  /// To map
  Map<String, dynamic> toJson() {
    Map<String, dynamic> map = {};
    map['openStyle'] = openStyle.value;
    map['pageBgClear'] = pageBgClear;
    map['pageBgColor'] = pageBgColor;
    map['darkStatusBar'] = darkStatusBar;
    map['hideStatusBar'] = hideStatusBar;
    map['hideBottomBar'] = hideBottomBar;
    map['hasOpenAnimation'] = hasOpenAnimation;
    return map;
  }
}

/// 样式
enum OpenStyle {
  push('Push'),
  present('Present'),
  presentFullScreen('PresentFullScreen'),
  dialog('Dialog');

  const OpenStyle(this.value);

  final String value;
}
