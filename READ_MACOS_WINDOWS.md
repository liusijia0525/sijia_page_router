# macOS 窗口与路由方案

`sijia_page_router` 的 macOS 版以 AppKit 窗口为单位管理页面。Flutter 窗口可以同时显示和交互，每个窗口拥有独立的 `FlutterEngine`、Dart isolate 和 Navigator。Native 窗口由 AppKit 控制器负责显示，可以和 Flutter 窗口同时存在。

## 窗口与页面

| 窗口类型 | 内容与导航 | 引擎 |
| --- | --- | --- |
| Flutter | `JJFlutterViewController` 承载 Flutter 界面，窗口内页面由该窗口的 Flutter Navigator 管理 | 每个窗口创建一个专属引擎 |
| Native | `NSViewController` 承载 AppKit 页面，获准打开的 Web 路由由 `JJWebViewController` 显示 | 无 |

启动时，`AppDelegate` 注册路由桥，`SceneDelegate` 将 Flutter 首页装入主窗口。新窗口由 `JJWindowFactory` 创建为独立的顶层 `NSWindow`，可移动、缩放、最小化和关闭。窗口禁止自动合并为系统标签页。`JJPageRouter` 记录每个窗口的控制器并跟踪焦点。 [AppDelegate](example/macos/Runner/AppDelegate.swift) · [窗口工厂](example/macos/Runner/src/ViewController/JJWindowFactory.swift) · [窗口路由](example/macos/Runner/src/PageRouter/JJPageRouter.swift)

```mermaid
flowchart LR
    R["JJPageRouter"]
    R --> A["Flutter 窗口 A"]
    R --> B["Flutter 窗口 B"]
    R --> C["Native 窗口"]
    A --> EA["引擎 A → Navigator A"]
    B --> EB["引擎 B → Navigator B"]
    C --> NC["AppKit 控制器"]
```

## 路由入口

以下是 Dart 在 macOS 上的用法。 [SJPageRouter](lib/sijia_page_router.dart)

| 调用 | 行为 |
| --- | --- |
| `open(flutterRequest)` | 调用 `SJPageRouter.initialize()` 注册的 Flutter 页面打开回调，在当前窗口的 Navigator 中跳转 |
| `open(nativeRequest)` | 通过原生路由桥打开 Native 窗口 |
| `openWindow(request)` | 通过原生路由桥显式打开窗口，窗口类型由路由决定 |
| `close(pageId: id)` | 当前 isolate 中已挂载的 Flutter 内部页由 Navigator 关闭。窗口宿主页 ID 由 AppKit 关闭对应窗口 |
| `close()` | 关闭调用方当前的宿主窗口 |
| `findForPageURL()`、`closeForPageURL()`、`closeForPageList()` | 按 URL 定位已打开的原生宿主窗口，再执行查找或关闭。重复 URL 取最近打开的匹配窗口 |
| `backToPageURL()` | 将目标窗口置前并聚焦，保留其他窗口及其 Navigator 状态 |

```dart
// 当前 Flutter 窗口内跳转
await SJPageRouter.open(
  SJPageRouteRequest(url: 'sijia://flutter/test'),
);

// 新建 Flutter 窗口
await SJPageRouter.openWindow(
  SJPageRouteRequest(url: 'sijia://flutter/test?title=Flutter'),
);

// 新建 Native 窗口
await SJPageRouter.openWindow(
  SJPageRouteRequest(url: 'sijia://native/test?title=Native'),
);
```

AppKit 窗口统一通过 `JJWindowFactory` 创建。`openStyle` 在 Flutter 窗口内可由 Navigator 决定呈现方式。原生开窗使用普通顶层窗口，背景颜色、透明度和窗口动画来自请求选项。 [窗口工厂](example/macos/Runner/src/ViewController/JJWindowFactory.swift) · [Flutter 路由回调示例](example/lib/routes_test/route_test_controller.dart)

## 窗口身份与跨窗口回调

- Flutter 窗口使用宿主 `pageId` 创建引擎。引擎通过 `main(args)` 将宿主 ID 交给 Dart，建立对应的窗口和路由上下文。窗口内页面各自使用路由 `pageId`。 [引擎创建](macos/Classes/SJFlutterEngineManager.m) · [Dart 启动](example/lib/main.dart)
- `getPageInfo('/')` 返回调用方引擎的宿主页信息。`getHostPageInfo(flutterPageId)` 用已登记的 Flutter 路由 ID 查找其所属窗口。 [宿主查询](macos/Classes/SJPageRoutePlugin.m)
- `fromPageId` 标识结果接收页，`fromFuncId` 随请求和结果传递供调用方区分请求。发送结果时先查找当前 isolate 的来源页，跨窗口时经原生桥找到目标控制器或 Flutter 路由所在的引擎，再由 Dart 分发到具体页面。 [Dart 结果入口](lib/sijia_page_router.dart) · [原生结果分发](macos/Classes/SJPageManager.m)

## 关窗与引擎释放

创建 Flutter 窗口时，示例为该窗口启动引擎并注册插件。`SJPageManager` 维护宿主 `pageId` 到引擎的映射。 [引擎注册](example/macos/Runner/src/Flutter/JJFlutterEngineManager.swift) · [引擎映射](macos/Classes/SJPageManager.m)

1. 点击窗口关闭按钮或调用 `close`，进入 AppKit 的 `windowWillClose`。路由器移除目标窗口的记录，为 Flutter 宿主发送 `onDisappear`，然后卸载窗口内容。
2. Flutter 控制器释放时发送 `onDestroy`。原生插件保留引擎，等待 Dart 回复 `acknowledgeDestroy`，超时兜底为 5 秒。
3. `SJPageManager` 移除该窗口的引擎映射，在控制器解绑后调用 `shutDownEngine`。其他 Flutter 窗口继续使用各自的引擎。

[窗口关闭](example/macos/Runner/src/PageRouter/JJPageRouter.swift) · [销毁确认](macos/Classes/SJPageRoutePlugin.m) · [引擎释放](macos/Classes/SJPageManager.m)

## 回归验证

`macos.windows` 检查两个窗口同时可见、绑定独立引擎、各自完成 Navigator 跳转、跨窗口回调返回主窗口的 Flutter 内部来源页，以及关闭其中一个窗口后释放其控制器和引擎。已有 macOS Debug 前台回归通过 14 个场景、193 项断言。早期从命令行直接启动时曾出现 Flutter 首帧超时，前台复跑通过。 [双窗口用例](example/lib/routes_test/route_test_macos.dart)

在项目根目录执行下面的命令可运行完整示例套件。将 `SJ_ROUTER_AUTORUN` 设为 `macos.windows` 可只运行双窗口用例。

```sh
cd example
flutter build macos --debug
open -n --env SJ_ROUTER_AUTORUN=1 build/macos/Build/Products/Debug/sijia_page_router_example.app
```
