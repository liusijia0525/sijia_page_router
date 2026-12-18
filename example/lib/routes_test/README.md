示例分为两组入口：

- 原生路由：UIKit 页面与独立 Flutter 引擎的 push、present、全屏呈现、find、按 URL 关闭、批量关闭和 back。按钮可手动打开页面，也可单独执行验证场景。
- Flutter 内部路由：同一引擎内的 Navigator push/pop(result)、replacement、removeRoute、重复路由名和 popUntil。观察者会把实际事件同步给原生 SJFlutterViewController，并比较双方路由表。

Android 原生组使用真实 Activity 和独立引擎 FlutterActivity / FlutterFragment；不会把 Android Activity 跳转描述为 UIKit、present 或全屏呈现。Android 示例从 SJPageRoutePlugin 读取原生路由栈，与 Dart observer 对照。同引擎及原生页面数量由真实引擎与 SJPageManager 验证。

Android 增加真实 Activity.recreate、Fragment hide/show 与 detach/attach、父页显隐顺序及子页创建/显示/隐藏/销毁交付检查。Dart 与原生记录分别采集，Dart onDestroy 缺失会明确失败；不会以 Activity.onDestroy 或 engine.destroy 代替。原生 resume/pause/hidden/hint 用于还原实际可见状态，Dart 回调逐条比较、不去重。

Android 自动运行由启动 Intent 的 SJ_ROUTER_AUTORUN=true 开启，SJ_ROUTER_STRESS_CYCLES 默认 30。预留 startDelayMillis 采集 PID / 基线后，先预热 5 次，再做默认 30 次原生 / Flutter 混合循环，在预热后及每 10 次记录 stress.checkpoint。每次检查真实栈恢复、引擎集合、Activity / Fragment / Engine 弱引用；生命周期交付失败会继续压力循环，栈或引擎未恢复则停止该场景避免串线。宿主 GC 请求不等于已证明释放，必须观察弱引用和 VM Service / 堆快照。page.firstFrame 携带 isolateId 与 instanceId，供真机核对不同 incarnation 和子 isolate 是否退出。测试结束保留界面和报告。

同一进程可通过宿主 RUN_AGAIN 启动参数触发 runTests，再运行同一个 controller；busy 时明确拒绝重叠。报告、用例、检查及压力 checkpoint 均标记 runIndex，历史数据累积保留，便于比较第二轮预热后的内存与旧引擎存活情况。

SJPageState.onResult 测试使用真实原生 / 跨引擎回调，逐次验证 name、token、value、fromPageId、fromFuncId、回调次数和顺序。Navigator.pop(result) 有自己的 Future 返回通道，单独验证。当前插件没有分发 SJPageRouteRequest.onResult 闭包，示例不会手调闭包假装该接口已支持。

当前自动场景验证同一个根接收页的多个请求及连续回调，不能据此证明多个不同接收页之间的隔离。各引擎 isolate 的异步错误独立记录，宿主会通过 snapshot.sessionFailures 汇总事件中的失败检查；根报告把其他引擎的失败加入 failed，并保留原始记录。仍应结合本次 session 全部引擎的 events.jsonl 与运行日志检查框架或系统错误。

自动启动由 iOS 示例宿主 bootstrap 返回的 autoRun 控制：只有根引擎且运行环境 SJ_ROUTER_AUTORUN=1 时自动执行。普通启动保留手动界面，子引擎只有请求 body 明确包含 childAction 时才自动发送回调 / 关闭。每个测试等待真实事件或快照条件，超时记为失败；日志统一通过 sijia_base_kit 的 SJLog 输出，Tag 为 PageRouter，tag1 为 SJRouteTest，并通过宿主 recordEvent / finish 保存。

该示例不修改 query 中字面 + 的现有语义。程序化 Navigator 跳转不等同于用户边缘滑动手势；手势可在手动页面检查。引擎集合、可选的弱引用存活快照用于验证路由关闭后的引用释放，不替代 Instruments 的进程堆泄漏采样。
