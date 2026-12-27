import 'package:simple_live_core/simple_live_core.dart';
import 'package:test/test.dart';

void main() {
  group('PlayerVolumePolicy', () {
    test('移动端基础段系统音量跟随音量百分比', () {
      expect(PlayerVolumePolicy.mobileSystemVolume(0), 0.0);
      expect(PlayerVolumePolicy.mobileSystemVolume(40), 0.4);
      expect(PlayerVolumePolicy.mobileSystemVolume(100), 1.0);
    });

    test('移动端增益段系统音量固定满格，回到 100 不产生跳变', () {
      expect(PlayerVolumePolicy.mobileSystemVolume(101), 1.0);
      expect(PlayerVolumePolicy.mobileSystemVolume(150), 1.0);
      expect(PlayerVolumePolicy.mobileSystemVolume(300), 1.0);
      expect(PlayerVolumePolicy.mobileSystemVolume(100), 1.0);
    });

    test('关闭音量增强后上限回到 100', () {
      expect(
        PlayerVolumePolicy.mobileSystemVolume(150, boostEnabled: false),
        1.0,
      );
      expect(
        PlayerVolumePolicy.internalVolume(
          mobile: true,
          muted: false,
          persisted: 150,
          boostEnabled: false,
        ),
        100.0,
      );
    });

    test('移动端内部音量：基础段保持播放器满格，增益段直接透传', () {
      expect(
        PlayerVolumePolicy.internalVolume(
          mobile: true,
          muted: false,
          persisted: 35,
        ),
        100.0,
      );
      expect(
        PlayerVolumePolicy.internalVolume(
          mobile: true,
          muted: false,
          persisted: 150,
        ),
        150.0,
      );
      expect(
        PlayerVolumePolicy.internalVolume(
          mobile: true,
          muted: true,
          persisted: 150,
        ),
        0.0,
      );
    });
  });
}