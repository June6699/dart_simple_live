import 'dart:convert';

import 'package:simple_live_app/app/log.dart';
import 'package:simple_live_app/models/db/follow_user.dart';
import 'package:simple_live_app/services/local_storage_service.dart';

/// 关注列表直播状态的本地快照。
///
/// 关注页的直播状态只存在内存里，进程重启后全部回到“加载中”，
/// 必须等一轮全量刷新才有结果，看起来就是“要手动刷新、而且慢”。
/// 这里把最近一次刷新得到的开播状态、封面、标题、开播时间落到设置里，
/// 下次启动或再次进入关注页时先还原，列表立即有内容，后台刷新再做覆盖。
class FollowStatusSnapshotStore {
  /// 超过这个时间的快照不再还原，避免展示过期状态
  static const Duration maxAge = Duration(hours: 12);

  /// 写盘节流，避免刷新过程中频繁落库
  static const Duration _saveInterval = Duration(seconds: 20);

  static DateTime? _lastSavedAt;

  /// 用本地快照填充列表的直播状态、封面、标题与开播时间。
  /// 只填充还没有数据的字段，不覆盖已经刷新出来的结果。
  static void restore(List<FollowUser> list) {
    if (list.isEmpty) {
      return;
    }
    try {
      final raw = LocalStorageService.instance.getValue<dynamic>(
        LocalStorageService.kFollowStatusSnapshot,
        "",
      );
      if (raw is! String || raw.isEmpty) {
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return;
      }
      final savedAt = (decoded["savedAt"] as num?)?.toInt() ?? 0;
      if (savedAt <= 0) {
        return;
      }
      final age = DateTime.now().millisecondsSinceEpoch - savedAt;
      if (age < 0 || age > maxAge.inMilliseconds) {
        return;
      }
      final items = decoded["items"];
      if (items is! Map) {
        return;
      }
      var restored = 0;
      for (final item in list) {
        final value = items[item.id];
        if (value is! Map) {
          continue;
        }
        final status = (value["status"] as num?)?.toInt() ?? 0;
        if (status != 1 && status != 2) {
          continue;
        }
        item.liveStatus.value = status;
        final cover = value["cover"]?.toString() ?? "";
        if (item.roomCover.trim().isEmpty && cover.isNotEmpty) {
          item.roomCover = cover;
        }
        final title = value["title"]?.toString() ?? "";
        if (item.roomTitle.trim().isEmpty && title.isNotEmpty) {
          item.roomTitle = title;
        }
        final liveStartTime = value["liveStartTime"]?.toString() ?? "";
        if (liveStartTime.isNotEmpty &&
            (item.liveStartTime == null || item.liveStartTime!.isEmpty)) {
          item.liveStartTime = liveStartTime;
        }
        restored++;
      }
      if (restored > 0) {
        Log.i("关注状态快照已还原：$restored 项");
      }
    } catch (e) {
      Log.logPrint(e);
    }
  }

  /// 保存当前列表的直播状态快照，默认 20 秒内只写一次
  static void save(List<FollowUser> list, {bool force = false}) {
    if (list.isEmpty) {
      return;
    }
    final now = DateTime.now();
    final lastSavedAt = _lastSavedAt;
    if (!force &&
        lastSavedAt != null &&
        now.difference(lastSavedAt) < _saveInterval) {
      return;
    }
    _lastSavedAt = now;
    final items = <String, Map<String, dynamic>>{};
    for (final item in list) {
      final status = item.liveStatus.value;
      if (status != 1 && status != 2) {
        continue;
      }
      items[item.id] = {
        "status": status,
        "cover": item.roomCover,
        "title": item.roomTitle,
        "liveStartTime": item.liveStartTime ?? "",
      };
    }
    if (items.isEmpty) {
      return;
    }
    try {
      LocalStorageService.instance.setValue(
        LocalStorageService.kFollowStatusSnapshot,
        jsonEncode({
          "savedAt": now.millisecondsSinceEpoch,
          "items": items,
        }),
      );
    } catch (e) {
      Log.logPrint(e);
    }
  }
}
