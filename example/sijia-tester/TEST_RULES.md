# 测试规则

## 1. Native 页面生命周期事件验证

验证以下生命周期事件，不允许遗漏，不允许重复调用：

- `onCreate`
- `onAppear`
- `onDisappear`
- `onDestroy`

必须验证以下 Flutter 代码中的生命周期处理：

- `SJPageRoutePlugin`: onCreate, onAppear, onDisappear, onDestroy;
- `SJPage`: onCreate, onAppear, onDisappear, onDestroy;

## 2. Flutter 页面生命周期事件验证

- `example/lib/base/base_page/base_page.dart`，验证 Flutter 和 Native 的 didPush、didPushNext、didPopNext、didPop。

## 3. Flutter PageRouteObserver

验证 flutterRouteList （Native） 逻辑。

- 验证 Android 的 SJFlutterActivity、SJFlutterFragment、SJFlutterFragmentActivity;

## 4. Flutter SJPageStack 逻辑验证

验证 Flutter 的 `SJPageStack` 逻辑。

## 5. Flutter SJPageRouter 逻辑验证

验证 Flutter 的 `SJPageRouter` 逻辑。

验证 `Flutter 页面生命周期`（didPush、didPop、didRemove、didReplace、didStartUserGesture、didStopUserGesture），可以通过 SJPageRoutePlugin 日志。

## 6. onResult 双向返回数据验证

验证 `onResult` 在以下两个方向的数据返回：

- Flutter 向 Flutter 返回数据。
- Native 向 Native 返回数据。
- Flutter 向 Native 返回数据。
- Native 向 Flutter 返回数据。

## 7. 验证侧滑关闭页面

- 场景：Flutter A → Flutter B → Native C → Flutter D
