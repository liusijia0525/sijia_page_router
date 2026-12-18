/// 页面容器管理
class PageContainer {
  PageContainer({
    required this.index,
  });

  /// 在父容器中的位置
  final int index;

  /// 容器名称
  String _name = '';
  String get name => _name.isEmpty ? 'unknown' : _name;
  String get displayName => '$name[$index]';

  /// 是否被选中
  bool _isSelected = false;
  bool get isSelected => _isSelected;

  /// 子容器列表
  final List<PageContainer> _children = [];
  List<PageContainer> get children => List.unmodifiable(_children);

  /// 获取子容器
  PageContainer? get({required int index}) {
    if (index < 0) {
      return null;
    }

    if (index >= _children.length) {
      for (int i = _children.length; i <= index; i++) {
        _children.add(PageContainer(index: i));
      }
    }

    final PageContainer container = _children[index];
    return container;
  }

  /// 选中子容器
  PageContainer? setSelected({required int index, required String name}) {
    // SJLog.d('setSelected()', {'index': index, 'name': name}, tag: 'PageRouter', tag1: 'PageContainer');

    if (index < 0) {
      return null;
    }

    if (index >= _children.length) {
      for (int i = _children.length; i <= index; i++) {
        _children.add(PageContainer(index: i));
      }
    }

    final PageContainer selected = _children[index];
    for (final child in _children) {
      child._isSelected = child == selected;
    }
    if (name.isNotEmpty) {
      selected._name = name;
    }
    return selected;
  }

  /// 当前层级选中的子容器
  PageContainer? getSelectedContainer() {
    for (final child in _children) {
      if (child._isSelected) {
        return child;
      }
    }
    return null;
  }

  /// 获取当前容器选中的链路列表
  List<PageContainer> get selectedContainerPathList {
    final List<PageContainer> path = [];
    PageContainer? selected = getSelectedContainer();
    while (selected != null) {
      path.add(selected);
      selected = selected.getSelectedContainer();
    }
    return path;
  }

  /// 获取当前容器选中的链路名称
  /// 示例：`首页(0)>推荐(0)>即将结拍(1)>商品卡片(5)`
  String get selectedContainerPath {
    return selectedContainerPathList.map((container) => container.displayName).join('>');
  }

  /// 用另一份容器的内部状态更新自身（Widget 重建时复用）
  void updateFrom(PageContainer other) {
    if (identical(this, other)) {
      return;
    }
    _name = other._name;
    _isSelected = other._isSelected;
    _children.clear();
    for (final PageContainer child in other._children) {
      final PageContainer copied = PageContainer(index: child.index);
      copied.updateFrom(child);
      _children.add(copied);
    }
  }
}
