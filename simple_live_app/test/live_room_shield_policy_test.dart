import 'package:simple_live_app/modules/live_room/live_room_shield_policy.dart';
import 'package:simple_live_app/modules/live_room/player/player_superchat_timing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SC 应用关键词和用户屏蔽', () {
    test('只有总屏蔽开关和 SC 开关同时开启时才应用', () {
      expect(
        shouldApplyShieldRulesToSuperChat(
          shieldEnabled: true,
          superChatShieldEnabled: true,
        ),
        isTrue,
      );
      expect(
        shouldApplyShieldRulesToSuperChat(
          shieldEnabled: true,
          superChatShieldEnabled: false,
        ),
        isFalse,
      );
      expect(
        shouldApplyShieldRulesToSuperChat(
          shieldEnabled: false,
          superChatShieldEnabled: true,
        ),
        isFalse,
      );
      expect(
        shouldApplyShieldRulesToSuperChat(
          shieldEnabled: false,
          superChatShieldEnabled: false,
        ),
        isFalse,
      );
    });
  });

  group('播放器 SC 展示时间', () {
    final now = DateTime(2027, 1, 2, 12, 0, 0);

    test('按真实结束时间计算剩余秒数，不再限制为 15 秒', () {
      expect(
        remainingSuperChatSeconds(
          now.add(const Duration(seconds: 60)),
          now,
        ),
        60,
      );
      expect(
        remainingSuperChatSeconds(
          now.add(const Duration(seconds: 15)),
          now,
        ),
        15,
      );
      expect(
        remainingSuperChatSeconds(
          now.add(const Duration(seconds: 3)),
          now,
        ),
        3,
      );
    });

    test('已到结束时间视为过期，不再显示', () {
      expect(isSuperChatExpired(now, now), isTrue);
      expect(
        isSuperChatExpired(now.subtract(const Duration(seconds: 1)), now),
        isTrue,
      );
      expect(
        isSuperChatExpired(now.add(const Duration(seconds: 1)), now),
        isFalse,
      );
      expect(
        remainingSuperChatSeconds(now, now),
        0,
      );
    });
  });
}
