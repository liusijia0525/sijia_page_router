import 'package:sijia_base_kit/sijia_base_kit.dart';
import 'package:sijia_page_router/page_route_request/page_route_request.dart';
import 'package:sijia_page_router/sijia_page_router.dart';
import 'package:sijia_page_router_example/base/base_page/base_page.dart';
import 'package:sijia_page_router_example/base/page_router/page_router.dart';

class TestPage03 extends BasePage {
  TestPage03({
    required super.pageId,
    required super.pageRouteRequest,
    super.key,
  });

  @override
  State<TestPage03> createState() => _State();
}

class _State extends BasePageState<TestPage03> {
  static const String _tag = 'PageRouter';
  static const String _tag1 = 'TestPage';
  static const String _tag2 = 'TestPage03';

  @override
  void initState() {
    super.initState();
    SJLog.d('initState()', null, tag: _tag, tag1: _tag1, tag2: _tag2);
  }

  @override
  void dispose() {
    SJLog.d('dispose()', null, tag: _tag, tag1: _tag1, tag2: _tag2);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('测试页面 - 03'),
      ),
      body: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'w400',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red, fontSize: 20, fontWeight: FontWeight.w400),
            ),
            const SizedBox(height: 12),
            const Text(
              'w500',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red, fontSize: 20, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            const Text(
              'w600',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red, fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            const Text(
              'w700',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red, fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            Text('333BBB', style: Theme.of(context).textTheme.headlineMedium),

            ///
            ElevatedButton(
              onPressed: () {
                // 发生返回数据
                PageRouter.sendPageRouteRespond(
                  pageRouteRequest: widget.pageRouteRequest,
                  name: 'test_03_callback',
                  info: {'bb3': 'cc3'},
                );
              },
              child: const Text('sendPageRouteRespond("test_03_callback")'),
            ),
          ],
        ),
      ),
    );
  }

  /// 收到返回结果
  @override
  void onResult(SJPageRouteRequest pageRouteRequest, String name, Map? info) {
    SJLog.d('TestPage03:: onResult()', {'name': name, 'info': info, 'fromPageId': pageRouteRequest.fromPageId, 'fromFuncId': pageRouteRequest.fromFuncId},
        tag: _tag, tag1: _tag1, tag2: _tag2);
  }
}
