import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:simple_live_tv_app/app/controller/app_settings_controller.dart';
import 'package:simple_live_tv_app/services/local_storage_service.dart';
import 'package:simple_live_tv_app/services/profile_backup_service.dart';

class _NoopSettingsController extends AppSettingsController {
  @override
  // Tests only need storage-backed import side effects.
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    Get.testMode = true;
    tempDir = await Directory.systemTemp.createTemp('tv_profile_backup_');
    Hive.init(tempDir.path);
    await Get.put(LocalStorageService()).init();
    Get.put<AppSettingsController>(_NoopSettingsController());
    Get.put(ProfileBackupService());
  });

  tearDown(() async {
    await Get.deleteAll(force: true);
    Get.reset();
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('device-local player settings survive TV profile import and strip',
      () async {
    final box = LocalStorageService.instance.settingsBox;
    await box.putAll({
      LocalStorageService.kPlayerVolume: 100.0,
      LocalStorageService.kVolumeBoostEnable: false,
      LocalStorageService.kHardwareDecode: true,
      LocalStorageService.kVideoRenderingAcceleration: true,
      LocalStorageService.kPlayerCompatMode: false,
      LocalStorageService.kPlayerBufferSize: 32,
      LocalStorageService.kMpvProfile: 'balanced',
      LocalStorageService.kThemeMode: 2,
      LocalStorageService.kDanmuSize: 40.0,
    });

    final settings = <String, dynamic>{
      LocalStorageService.kPlayerVolume: 20.0,
      LocalStorageService.kVolumeBoostEnable: true,
      LocalStorageService.kHardwareDecode: false,
      LocalStorageService.kVideoRenderingAcceleration: false,
      LocalStorageService.kPlayerCompatMode: true,
      LocalStorageService.kPlayerBufferSize: 64,
      LocalStorageService.kMpvProfile: 'quality',
      LocalStorageService.kThemeMode: 1,
      LocalStorageService.kDanmuSize: 42.0,
    };
    final stripped = ProfileBackupService.stripDeviceLocalSettings(settings);
    expect(stripped, {
      LocalStorageService.kThemeMode: 1,
      LocalStorageService.kDanmuSize: 42.0,
    });
    for (final key in ProfileBackupService.deviceLocalSettings) {
      expect(ProfileBackupService.isExcludedSetting(key), isTrue, reason: key);
    }
    expect(
      ProfileBackupService.isExcludedSetting(LocalStorageService.kThemeMode),
      isFalse,
    );

    final summary = await ProfileBackupService.instance.importProfileMap(
      {'settings': settings},
      overwrite: true,
      options: const ProfileImportOptions(
        settings: true,
        shields: false,
        follows: false,
        histories: false,
      ),
    );

    expect(summary.settings, 2);
    expect(box.get(LocalStorageService.kPlayerVolume), 100.0);
    expect(box.get(LocalStorageService.kVolumeBoostEnable), false);
    expect(box.get(LocalStorageService.kHardwareDecode), true);
    expect(box.get(LocalStorageService.kVideoRenderingAcceleration), true);
    expect(box.get(LocalStorageService.kPlayerCompatMode), false);
    expect(box.get(LocalStorageService.kPlayerBufferSize), 32);
    expect(box.get(LocalStorageService.kMpvProfile), 'balanced');
    expect(box.get(LocalStorageService.kThemeMode), 1);
    expect(box.get(LocalStorageService.kDanmuSize), 42.0);
  });
}
