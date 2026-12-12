import 'package:flutter/material.dart';
import 'package:sijia_base_kit/sijia_base_kit.dart';
import 'package:sijia_page_router/page_route_request/page_route_request.dart';
import 'package:sijia_page_router/sijia_page_router.dart';
import 'package:sijia_page_router_example/base/base_page/base_page.dart';
import 'package:sijia_page_router_example/base/page_router/page_router.dart';
import 'package:sijia_page_router_example/pages/test/test_page02.dart';

class TestPage01 extends BasePage {
  TestPage01({
    required super.pageId,
    required super.pageRouteRequest,
    super.key,
  });

  @override
  State<TestPage01> createState() => _State();
}

class _State extends BasePageState<TestPage01> {
  static const String _tag = 'PageRouter';
  static const String _tag1 = 'TestPage';
  static const String _tag2 = 'TestPage01';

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
        title: const Text('测试页面 - 01'),
      ),
      body: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            const SizedBox(width: double.infinity, height: 12),
            FutureBuilder<bool>(
              future: SJNetworkPlugin.isAvailable(),
              builder: (context, snapshot) {
                return LayoutBuilder(builder: (context, constraints) {
                  return ConstrainedBox(
                    constraints: constraints,
                    child: Container(
                      color: Colors.red,
                      child: Text('NetworkPlugin.isAvailable=${snapshot.data}'),
                    ),
                  );
                });
              },
            ),
            const SizedBox(height: 12),

            ///
            ElevatedButton(
              onPressed: () {
                // 发生返回数据
                PageRouter.sendPageRouteRespond(
                  name: 'test_01_callback',
                  info: {'bb1': 'cc1'},
                  pageRouteRequest: widget.pageRouteRequest,
                );
              },
              child: const Text('sendPageRouteRespond("test_01_callback")'),
            ),
            ElevatedButton(
              onPressed: () {
                /// Flutter Push
                final String pageId = SJUniqueKey.key();
                SJPageRouteRequest pageRouteRequest = SJPageRouteRequest(url: 'sijia://flutter/test_02', fromPageId: widget.pageId, fromFuncId: 'a1111111a');
                TestPage02 page = TestPage02(pageId: pageId, pageRouteRequest: pageRouteRequest);
                Navigator.of(context).push(MaterialPageRoute(
                  settings: const RouteSettings(name: 'test_02'),
                  builder: (context) => page,
                ));
              },
              child: const Text('useFlutterPush'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                SJPageRouteRequest pageRouteRequest = SJPageRouteRequest(url: 'sijia://flutter/test_02', fromPageId: widget.pageId, fromFuncId: 'a1111111a');
                pageRouteRequest.options.hideBottomBar = true;
                pageRouteRequest.options.pageBgClear = false;
                pageRouteRequest.options.pageBgColor = '#88333333';
                pageRouteRequest.options.openStyle = OpenStyle.present;
                PageRouter.open(pageRouteRequest);
              },
              child: const Text('present'),
            ),
            ElevatedButton(
              onPressed: () {
                SJPageRouteRequest pageRouteRequest = SJPageRouteRequest(url: 'sijia://flutter/test_02', fromPageId: widget.pageId, fromFuncId: 'a1111111a');
                pageRouteRequest.options.hideBottomBar = true;
                pageRouteRequest.options.pageBgClear = false;
                pageRouteRequest.options.pageBgColor = '#88333333';
                PageRouter.open(pageRouteRequest);
              },
              child: const Text('push'),
            ),
            const SizedBox(height: 12),
            const Text('123'),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  void onResult(SJPageRouteRequest pageRouteRequest, String name, Map? info) {
    SJLog.d('onResult()', {'name': name, 'info': info, 'fromPageId': pageRouteRequest.fromPageId, 'fromFuncId': pageRouteRequest.fromFuncId},
        tag: _tag, tag1: _tag1, tag2: _tag2);
  }
}
