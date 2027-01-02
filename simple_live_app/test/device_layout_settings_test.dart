import 'package:flutter_test/flutter_test.dart';
import 'package:simple_live_app/services/local_storage_service.dart';
import 'package:simple_live_app/services/profile_backup_service.dart';

void main() {
  test('layout corrections and player engine settings stay on the device', () {
    final settings = <String, dynamic>{
      LocalStorageService.kMobileTopExtraInset: 24,
      LocalStorageService.kMobileBottomExtraInset: 12,
      LocalStorageService.kPlayerFullscreenOrientation: 2,
      LocalStorageService.kThemeMode: 2,
      LocalStorageService.kHardwareDecode: false,
      LocalStorageService.kPlayerVolume: 20.0,
      LocalStorageService.kVolumeBoostEnable: true,
      LocalStorageService.kMpvProfile: 'quality',
      LocalStorageService.kPlayerCompatMode: true,
      LocalStorageService.kPlayerBufferSize: 32,
      LocalStorageService.kVideoRenderingAcceleration: false,
      LocalStorageService.kMpvAdvancedOptions: 'hwdec=no',
      LocalStorageService.kCustomPlayerOutput: true,
      LocalStorageService.kVideoOutputDriver: 'mediacodec_embed',
      LocalStorageService.kVideoHardwareDecoder: 'no',
      LocalStorageService.kWindowsGpuPreference: 1,
      LocalStorageService.kAudioOutputDriver: 'wasapi',
      LocalStorageService.kImportedMpvConfPath: '/tmp/mpv.conf',
    };

    final exported = ProfileBackupService.stripDeviceLocalSettings(settings);

    expect(exported, {
      LocalStorageService.kThemeMode: 2,
    });
    for (final key in ProfileBackupService.deviceLocalSettings) {
      expect(ProfileBackupService.isExcludedSetting(key), isTrue);
      if (key != LocalStorageService.kDouyuDeviceId) {
        expect(settings.containsKey(key), isTrue);
      }
    }
    expect(
      ProfileBackupService.isExcludedSetting(LocalStorageService.kThemeMode),
      isFalse,
    );
    expect(settings[LocalStorageService.kMobileTopExtraInset], 24);
    expect(settings[LocalStorageService.kPlayerVolume], 20.0);
    expect(settings[LocalStorageService.kHardwareDecode], false);
  });
}
