import 'package:sijia_base_kit/network/network.dart';
import 'package:tuple/tuple.dart';

/// 页面停留时长
class PageDuration {
  /// 页面停留时长缓存列表
  final List<_Range> _list = [];

  /// 进入页面
  Future<void> didAppear() async {
    if (_list.isNotEmpty && _list.last.timeEnd <= 0) return;
    final int timeStart = DateTime.now().millisecondsSinceEpoch;
    final SJTrafficInfo? networkTraffic = await SJNetwork.getTrafficSnapshot();
    final int uploadedStart = networkTraffic?.uploadedBytes ?? -1;
    final int downloadedStart = networkTraffic?.downloadedBytes ?? -1;
    _list.add(_Range(timeStart, 0, uploadedStart, -1, downloadedStart, -1));
  }

  /// 离开页面
  Future<void> didDisappear() async {
    if (_list.isEmpty || _list.last.timeEnd > 0) return;
    final int timeEnd = DateTime.now().millisecondsSinceEpoch;
    final SJTrafficInfo? networkTraffic = await SJNetwork.getTrafficSnapshot();
    final int uploadedEnd = networkTraffic?.uploadedBytes ?? -1;
    final int downloadedEnd = networkTraffic?.downloadedBytes ?? -1;
    _list.last.timeEnd = timeEnd;
    if (_list.last.uploadedStart >= 0 && _list.last.downloadedStart >= 0 && uploadedEnd >= 0 && downloadedEnd >= 0) {
      _list.last.uploadedEnd = uploadedEnd;
      _list.last.downloadedEnd = downloadedEnd;
    }
  }

  /// 清空数据
  void clear() {
    _list.clear();
  }

  /// 用另一份时长记录的内部状态更新自身（Widget 重建时复用）
  void updateFrom(PageDuration other) {
    if (identical(this, other)) {
      return;
    }
    _list
      ..clear()
      ..addAll(other._list);
  }

  /// 获取页面停留时长（秒）
  int getPageDuration() {
    int duration = 0;
    for (int i = 0; i < _list.length; i++) {
      final item = _list[i];
      if (i == _list.length - 1) {
        final int now = DateTime.now().millisecondsSinceEpoch;
        final int end = item.timeEnd > 0 ? item.timeEnd : now;
        if (end > item.timeStart && item.timeStart > 0) {
          duration += end - item.timeStart;
        }
      } else if (item.timeStart > 0 && item.timeEnd > 0 && item.timeEnd > item.timeStart) {
        duration += item.timeEnd - item.timeStart;
      }
    }
    const int maxPageDuration = 60 * 60 * 48 * 1000;
    if (duration > maxPageDuration) {
      duration = maxPageDuration;
    }
    return duration ~/ 1000;
  }

  /// 获取页面流量（字节）
  Future<Tuple2<int, int>> getPageTraffic() async {
    int uploaded = 0;
    int downloaded = 0;
    for (int i = 0; i < _list.length; i++) {
      final item = _list[i];
      if (i == _list.length - 1) {
        int uploadedEnd = item.uploadedEnd;
        int downloadedEnd = item.downloadedEnd;
        if (item.timeEnd <= 0) {
          final SJTrafficInfo? networkTraffic = await SJNetwork.getTrafficSnapshot();
          uploadedEnd = networkTraffic?.uploadedBytes ?? -1;
          downloadedEnd = networkTraffic?.downloadedBytes ?? -1;
        }
        if (item.timeStart > 0) {
          if (item.uploadedStart >= 0 && uploadedEnd >= 0 && uploadedEnd > item.uploadedStart) {
            uploaded += uploadedEnd - item.uploadedStart;
          }
          if (item.downloadedStart >= 0 && downloadedEnd >= 0 && downloadedEnd > item.downloadedStart) {
            downloaded += downloadedEnd - item.downloadedStart;
          }
        }
      } else if (item.timeStart > 0 && item.timeEnd > 0 && item.timeEnd > item.timeStart) {
        if (item.uploadedStart >= 0 && item.uploadedEnd >= 0 && item.uploadedEnd > item.uploadedStart) {
          uploaded += item.uploadedEnd - item.uploadedStart;
        }
        if (item.downloadedStart >= 0 && item.downloadedEnd >= 0 && item.downloadedEnd > item.downloadedStart) {
          downloaded += item.downloadedEnd - item.downloadedStart;
        }
      }
    }
    return Tuple2(uploaded, downloaded);
  }
}

/// 页面停留时长区间（毫秒）
class _Range {
  _Range(
    this.timeStart,
    this.timeEnd,
    this.uploadedStart,
    this.uploadedEnd,
    this.downloadedStart,
    this.downloadedEnd,
  );

  int timeStart;
  int timeEnd;
  int uploadedStart;
  int uploadedEnd;
  int downloadedStart;
  int downloadedEnd;
}
