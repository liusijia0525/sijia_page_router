import 'package:sijia_page_router_example/base/base_page/base_page.dart';

class CommonPage extends BasePage {
  CommonPage({
    super.key,
    required super.pageId,
    required super.pageRouteRequest,
    required this.child,
  });

  final Widget child;

  @override
  State<CommonPage> createState() => _CommonPageState();
}

class _CommonPageState extends BasePageState<CommonPage> {
  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
