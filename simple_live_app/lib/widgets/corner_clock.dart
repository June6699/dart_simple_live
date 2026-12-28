import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:simple_live_app/app/controller/app_settings_controller.dart';

/// 全屏状态悬浮层（当前仅时钟）
/// 显示在画面角落或顶部中间，不随控制栏显隐消失；挂载于全屏层。
class CornerClock extends StatefulWidget {
  /// 安全区边距（避开刘海、桌面任务栏等），与全屏控制栏同源
  final EdgeInsets safeArea;

  /// 控制栏是否处于显示状态（未锁定），用于“呼出控制栏时显示”模式
  final bool controlsVisible;

  const CornerClock({
    required this.safeArea,
    required this.controlsVisible,
    Key? key,
  }) : super(key: key);

  @override
  State<CornerClock> createState() => _CornerClockState();
}

class _CornerClockState extends State<CornerClock> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _onTick(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onTick() {
    if (!mounted) {
      return;
    }
    // 关闭时不刷新
    if (AppSettingsController.instance.playerClockDisplayMode.value ==
        AppSettingsController.kPlayerStatusDisplayOff) {
      return;
    }
    final now = DateTime.now();
    // HH:mm 每分钟才变化一次，无需每秒重建
    if (_format(now) != _format(_now)) {
      setState(() {
        _now = now;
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

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;
    return Obx(
      () {
        final mode = settings.playerClockDisplayMode.value;
        if (mode == AppSettingsController.kPlayerStatusDisplayOff) {
          return const SizedBox.shrink();
        }
        if (mode == AppSettingsController.kPlayerStatusDisplayWithControls &&
            !widget.controlsVisible) {
          return const SizedBox.shrink();
        }
        return IgnorePointer(
          child: Align(
            alignment: _alignment(settings.playerClockPosition.value),
            child: Padding(
              padding: widget.safeArea + const EdgeInsets.all(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _format(_now),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
