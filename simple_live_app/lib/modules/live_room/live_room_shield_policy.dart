/// SC / 头条是否参与关键词屏蔽和用户屏蔽。
///
/// 只决定关键词/用户规则是否作用于 SC，并不会单独屏蔽全部 SC；
/// 总屏蔽开关或 SC 开关任一关闭时都不应用这些规则。
bool shouldApplyShieldRulesToSuperChat({
  required bool shieldEnabled,
  required bool superChatShieldEnabled,
}) {
  return shieldEnabled && superChatShieldEnabled;
}
