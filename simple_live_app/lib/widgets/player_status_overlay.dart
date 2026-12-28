import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:simple_live_app/app/controller/app_settings_controller.dart';
import 'package:simple_live_app/app/platform_utils.dart';
import 'package:simple_live_app/services/device_battery_service.dart';

/// 全屏状态悬浮层：时钟与移动端电量
/// 显示在画面四角或顶部中间；同位置时自动横向并排。
class PlayerStatusOverlay extends StatefulWidget {
  /// 胶囊高度，供 SuperChat 等相邻浮层计算避让距离
  static const double pillHeight = 28;

  /// 控制栏高度占位：控制栏显示时状态胶囊向内容区缩进的距离
  static const double controlBarInset = 48;

  /// 安全区边距（避开刘海、桌面任务栏等），与全屏控制栏同源
  final EdgeInsets safeArea;

  /// 控制栏是否处于显示状态（未锁定），用于“呼出控制栏时显示”模式
  final bool controlsVisible;

  const PlayerStatusOverlay({
    required this.safeArea,
    required this.controlsVisible,
    Key? key,
  }) : super(key: key);

  static bool _isModeVisible(int mode, bool controlsVisible) {
    if (mode == AppSettingsController.kPlayerStatusDisplayOff) {
      return false;
    }
    if (mode == AppSettingsController.kPlayerStatusDisplayWithControls) {
      return controlsVisible;
    }
    return mode == AppSettingsController.kPlayerStatusDisplayAlways;
  }

  static bool isClockVisible(
    AppSettingsController settings, {
    required bool controlsVisible,
  }) {
    return _isModeVisible(
      settings.playerClockDisplayMode.value,
      controlsVisible,
    );
  }

  static bool isBatteryVisible(
    AppSettingsController settings, {
    required bool controlsVisible,
  }) {
    if (!PlatformUtils.isMobileApp) {
      return false;
    }
    return _isModeVisible(
      settings.playerBatteryDisplayMode.value,
      controlsVisible,
    );
  }

  static bool hasVisibleItemAt(
    AppSettingsController settings,
    int position, {
    required bool controlsVisible,
  }) {
    if (settings.playerClockPosition.value == position &&
        isClockVisible(settings, controlsVisible: controlsVisible)) {
      return true;
    }
    if (settings.playerBatteryPosition.value == position &&
        isBatteryVisible(settings, controlsVisible: controlsVisible)) {
      return true;
    }
    return false;
  }

  @override
  State<PlayerStatusOverlay> createState() => _PlayerStatusOverlayState();
}

class _PlayerStatusOverlayState extends State<PlayerStatusOverlay>
    with WidgetsBindingObserver {
  Timer? _timer;
  Timer? _batteryTimer;
  DateTime _now = DateTime.now();
  DeviceBatteryStatus? _battery;
  bool _batteryLoading = false;
  DateTime? _lastBatteryAttempt;

  static const _textStyle = TextStyle(
    color: Colors.white,
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _onTick(),
    );
    _batteryTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refreshBattery(),
    );
    _refreshBattery();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _batteryTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshBattery();
    }
  }

  void _onTick() {
    if (!mounted) {
      return;
    }
    final settings = AppSettingsController.instance;
    if (settings.playerClockDisplayMode.value !=
        AppSettingsController.kPlayerStatusDisplayOff) {
      final now = DateTime.now();
      // HH:mm 每分钟才变化一次，无需每秒重建
      if (_format(now) != _format(_now)) {
        setState(() {
          _now = now;
        });
      }
    }
    if (PlatformUtils.isMobileApp &&
        settings.playerBatteryDisplayMode.value !=
            AppSettingsController.kPlayerStatusDisplayOff &&
        _battery == null) {
      _refreshBattery();
    }
  }

  Future<void> _refreshBattery() async {
    if (!mounted || !PlatformUtils.isMobileApp || _batteryLoading) {
      return;
    }
    final settings = AppSettingsController.instance;
    if (settings.playerBatteryDisplayMode.value ==
        AppSettingsController.kPlayerStatusDisplayOff) {
      return;
    }
    final lastAttempt = _lastBatteryAttempt;
    if (lastAttempt != null &&
        DateTime.now().difference(lastAttempt) <
            const Duration(seconds: 10)) {
      return;
    }
    _batteryLoading = true;
    _lastBatteryAttempt = DateTime.now();
    final status = await DeviceBatteryService.instance.getStatus();
    _batteryLoading = false;
    if (!mounted) {
      return;
    }
    if (status == null) {
      if (_battery != null) {
        setState(() {
          _battery = null;
        });
      }
      return;
    }
    if (_battery?.level != status.level ||
        _battery?.charging != status.charging) {
      setState(() {
        _battery = status;
      });
    }
  }

  String _format(DateTime time) {
    return "${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}";
  }

  Alignment _alignment(int position) {
    switch (position) {
      case AppSettingsController.kPlayerStatusPositionTopLeft:
        return Alignment.topLeft;
      case AppSettingsController.kPlayerStatusPositionTopCenter:
        return Alignment.topCenter;
      case AppSettingsController.kPlayerStatusPositionBottomLeft:
        return Alignment.bottomLeft;
      case AppSettingsController.kPlayerStatusPositionBottomRight:
        return Alignment.bottomRight;
      default:
        return Alignment.topRight;
    }
  }

  EdgeInsets _positionPadding(int position) {
    final safe = widget.safeArea;
    final controlsInset =
        widget.controlsVisible ? PlayerStatusOverlay.controlBarInset : 0.0;
    switch (position) {
      case AppSettingsController.kPlayerStatusPositionTopLeft:
        return EdgeInsets.only(
          top: safe.top + 12 + controlsInset,
          left: safe.left + 12,
        );
      case AppSettingsController.kPlayerStatusPositionTopCenter:
        return EdgeInsets.only(top: safe.top + 12 + controlsInset);
      case AppSettingsController.kPlayerStatusPositionBottomLeft:
        return EdgeInsets.only(
          bottom: safe.bottom + 12 + controlsInset,
          left: safe.left + 12,
        );
      case AppSettingsController.kPlayerStatusPositionBottomRight:
        return EdgeInsets.only(
          bottom: safe.bottom + 12 + controlsInset,
          right: safe.right + 12,
        );
      default:
        return EdgeInsets.only(
          top: safe.top + 12 + controlsInset,
          right: safe.right + 12,
        );
    }
  }

  Widget _buildClockItem() {
    return Text(
      _format(_now),
      style: _textStyle,
    );
  }

  Widget _buildBatteryItem(DeviceBatteryStatus battery) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          battery.charging
              ? Icons.battery_charging_full
              : Icons.battery_std,
          size: 16,
          color: Colors.white,
        ),
        const SizedBox(width: 3),
        Text(
          "${battery.level}%",
          style: _textStyle,
        ),
      ],
    );
  }

  Widget _buildPill(List<Widget> items) {
    final children = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) {
        children.add(const SizedBox(width: 8));
      }
      children.add(items[i]);
    }
    return Container(
      height: PlayerStatusOverlay.pillHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;
    return Obx(
      () {
        final showClock = PlayerStatusOverlay.isClockVisible(
          settings,
          controlsVisible: widget.controlsVisible,
        );
        final showBattery = PlayerStatusOverlay.isBatteryVisible(
              settings,
              controlsVisible: widget.controlsVisible,
            ) &&
            _battery != null;
        if (!showClock && !showBattery) {
          return const SizedBox.shrink();
        }
        final groups = <int, List<Widget>>{};
        if (showClock) {
          groups
              .putIfAbsent(settings.playerClockPosition.value, () => [])
              .add(_buildClockItem());
        }
        if (showBattery) {
          groups
              .putIfAbsent(settings.playerBatteryPosition.value, () => [])
              .add(_buildBatteryItem(_battery!));
        }
        return IgnorePointer(
          child: SizedBox.expand(
            child: Stack(
              fit: StackFit.expand,
              children: [
                for (final entry in groups.entries)
                  Align(
                    key: ValueKey(entry.key),
                    alignment: _alignment(entry.key),
                    child: AnimatedPadding(
                      padding: _positionPadding(entry.key),
                      duration: const Duration(milliseconds: 200),
                      child: _buildPill(entry.value),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}