import 'package:flutter/services.dart';
import 'package:simple_live_app/app/log.dart';
import 'package:simple_live_app/app/platform_utils.dart';

/// 设备电量状态
class DeviceBatteryStatus {
  /// 电量百分比，0~100
  final int level;

  /// 是否正在充电（含已充满）
  final bool charging;

  const DeviceBatteryStatus({
    required this.level,
    required this.charging,
  });
}

/// 移动端设备电量读取
/// 仅 Android / iOS 接入原生通道；其他平台直接返回 null，不触发任何调用。
class DeviceBatteryService {
  DeviceBatteryService._();

  static final DeviceBatteryService instance = DeviceBatteryService._();

  static const MethodChannel _channel =
      MethodChannel('simple_live/device_battery');

  Future<DeviceBatteryStatus?> getStatus() async {
    if (!PlatformUtils.isMobileApp) {
      return null;
    }
    try {
      final result = await _channel.invokeMethod<Map>('getBatteryStatus');
      if (result == null) {
        return null;
      }
      final level = (result['level'] as num?)?.toInt();
      if (level == null || level < 0) {
        return null;
      }
      return DeviceBatteryStatus(
        level: level.clamp(0, 100),
        charging: result['charging'] == true,
      );
    } catch (e) {
      Log.logPrint(e);
      return null;
    }
  }
}