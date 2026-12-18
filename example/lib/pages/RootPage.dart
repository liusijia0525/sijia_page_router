import 'package:sijia_base_kit/sijia_base_kit.dart';
import 'package:sijia_page_router/sijia_page_router.dart';
import 'package:sijia_page_router_example/base/base_page/base_page.dart';
import 'package:sijia_page_router_example/base/page_router/page_router.dart';
import 'package:sijia_page_router_example/pages/test/test_page01.dart';

const String _tag = 'PageRouter';
const String _tag1 = 'TestPage';
const String _tag2 = 'RootPage';

class RootPage extends BasePage {
  RootPage({
    required super.pageId,
    required super.pageRouteRequest,
    super.key,
  });

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends BasePageState<RootPage> {
  int counter = 0;

  final SJDataModel<String> _pageId = SJDataModel<String>('查找页面');

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('sijia_page_router'),
      ),
      body: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () {
                setState(() {
                  counter++;
                });
              },
              child: Text('Increment Counter: $counter'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(MaterialPageRoute(
                  settings: const RouteSettings(name: 'test_01'),
                  builder: (context) => TestPage01(
                    pageId: 'TestPage01',
                    pageRouteRequest: SJPageRouteRequest(
                      url: 'sijia://flutter/test_01',
                      fromPageId: widget.pageId,
                      fromFuncId: 'e1111111e',
                    ),
                  ),
                ));
              },
              child: const Text('flutter-push("sijia://flutter/test_01")'),
            ),
            ElevatedButton(
              onPressed: () {
                PageRouter.open(SJPageRouteRequest(
                  url: 'sijia://native/pages/Test01',
                  body: {'abc': '456'},
                ));
              },
              child: const Text('native-push("sijia://native/pages/Test01")'),
            ),
            ElevatedButton(
              onPressed: () {
                PageRouter.open(SJPageRouteRequest(
                  url: 'sijia://flutter/test_01',
                  body: {'abc': '123'},
                ));
              },
              child: const Text('open("sijia://flutter/test_01")'),
            ),
            ElevatedButton(
              onPressed: () {
                SJPageRouter.close();
              },
              child: const Text('关闭当前页面'),
            ),
            ElevatedButton(
              onPressed: () {
                SJPageRouter.closeForPageURL(pageURL: 'sijia://flutter/main');
              },
              child: const Text('关闭指定页面'),
            ),
            ElevatedButton(
              onPressed: () {
                SJPageRouter.closeForPageList(pageList: ['sijia://flutter/main', 'sijia://flutter/main']);
              },
              child: const Text('关闭多个页面'),
            ),
            ElevatedButton(
              onPressed: () {
                SJPageRouter.backToPageURL(pageURL: 'page://page1');
              },
              child: const Text('返回到某个页面'),
            ),
            SJWidget(_pageId, builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  /// 查找页面，返回PageId，为空(空串)则不存在
                  _pageId.value = await SJPageRouter.findForPageURL(pageURL: 'sijia://flutter/main');
                  SJLog.i('findForPageURL(), pageId=${_pageId.value}', null, tag: _tag);
                },
                child: Text(_pageId.value),
              );
            }),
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
