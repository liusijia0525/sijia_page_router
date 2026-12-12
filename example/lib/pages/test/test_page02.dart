import 'package:sijia_base_kit/sijia_base_kit.dart';
import 'package:sijia_page_router/page_route_request/page_route_request.dart';
import 'package:sijia_page_router/sijia_page_router.dart';
import 'package:sijia_page_router_example/base/base_page/base_page.dart';
import 'package:sijia_page_router_example/base/page_router/page_router.dart';

class TestPage02 extends BasePage {
  TestPage02({
    required super.pageId,
    required super.pageRouteRequest,
    super.key,
  });

  @override
  State<TestPage02> createState() => _State();
}

class _State extends BasePageState<TestPage02> {
  static const String _tag = 'PageRouter';
  static const String _tag1 = 'TestPage';
  static const String _tag2 = 'TestPage02';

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
        title: const Text('测试页面 - 02'),
      ),
      body: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              '222AAA',
              textAlign: TextAlign.left,
              style: TextStyle(color: Colors.red, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const Text(
              '222BBB',
              textAlign: TextAlign.right,
              style: TextStyle(color: Colors.yellow, fontSize: 20, fontWeight: FontWeight.bold),
            ),

            ///
            ElevatedButton(
              onPressed: () {
                // 发生返回数据
                PageRouter.sendPageRouteRespond(
                  pageRouteRequest: widget.pageRouteRequest,
                  name: 'test_02_callback',
                  info: {'bb2': 'cc2'},
                );
              },
              child: const Text('sendPageRouteRespond("test_02_callback")'),
            ),
            ElevatedButton(
              onPressed: () {
                // 关闭页面
                SJPageRouter.close(animated: true);
              },
              child: const Text('closePage()'),
            ),
            ElevatedButton(
              onPressed: () {
                SJPageRouteRequest pageRouteRequest = SJPageRouteRequest(url: 'sijia://flutter/test_03', fromPageId: widget.pageId, fromFuncId: 'b22222b');
                pageRouteRequest.options.hideBottomBar = true;
                pageRouteRequest.options.pageBgClear = false;
                pageRouteRequest.options.pageBgColor = '#0000FF';
                PageRouter.open(pageRouteRequest);
              },
              child: const Text('open("test_03")'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void onResult(SJPageRouteRequest pageRouteRequest, String name, Map? info) {
    SJLog.d('TestPage02:: onResult()', {'name': name, 'info': info, 'fromPageId': pageRouteRequest.fromPageId, 'fromFuncId': pageRouteRequest.fromFuncId},
        tag: _tag, tag1: _tag1, tag2: _tag2);
  }
}
