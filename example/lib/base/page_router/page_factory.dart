import 'package:sijia_page_router/page_route_request/page_route_request.dart';
import 'package:sijia_page_router_example/base/base_page/base_page.dart';
import 'package:sijia_page_router_example/pages/test/test_page01.dart';
import 'package:sijia_page_router_example/pages/test/test_page02.dart';
import 'package:sijia_page_router_example/pages/test/test_page03.dart';

class PageFactory {
  static BasePage create(String pageId, SJPageRouteRequest pageRouteRequest) {
    final url = pageRouteRequest.getUrlHead();
    switch (url) {
      case 'sijia://flutter/test_01':
        return TestPage01(pageId: pageId, pageRouteRequest: pageRouteRequest);
      case 'sijia://flutter/test_02':
        return TestPage02(pageId: pageId, pageRouteRequest: pageRouteRequest);
      case 'sijia://flutter/test_03':
        return TestPage03(pageId: pageId, pageRouteRequest: pageRouteRequest);
      default:
        throw Exception('Unknown page: $url');
    }
  }
}
