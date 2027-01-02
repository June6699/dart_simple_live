/// 播放器 SC 浮层的展示时间计算。
///
/// 以 SC 真实的 [endTime] 为唯一基准，不再使用固定的 15 秒上限；
/// 同一 SC 轮询刷新时只在 endTime 变化时更新过期时间，不会重置倒计时。
bool isSuperChatExpired(DateTime endTime, DateTime now) {
  return !endTime.isAfter(now);
}

int remainingSuperChatSeconds(DateTime endTime, DateTime now) {
  final remaining = endTime.difference(now);
  if (remaining <= Duration.zero) {
    return 0;
  }
  return (remaining.inMilliseconds / 1000).ceil();
}
