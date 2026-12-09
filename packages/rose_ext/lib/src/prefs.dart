import 'dart:async';

/// 宿主内置偏好作用域。
enum RosePrefScope {
  /// 全局设备级偏好（与当前登录账号无关）。
  global,

  /// 按当前登录账号隔离的偏好；未登录或游客态下不可读写。
  account,
}

/// 单条宿主偏好的值类型。
enum RosePrefType {
  string,
  boolean,
  integer,
  stringList,
  jsonMap,
}

/// 宿主内置偏好的已知白名单键常量（自 SDK 1.3.0 起提供）。
abstract final class RosePrefKeys {
  /// 设置 → 聊天 → 欢迎进房文案（按账号隔离，即时生效于一键欢迎功能）。
  static const String chatWelcomeTemplate = 'chat.welcomeTemplate';
}

/// 偏好键的静态元数据（供同步类扩展探测宿主能力与版本兼容）。
final class RosePrefDescriptor {
  const RosePrefDescriptor({
    required this.key,
    required this.type,
    required this.scope,
    required this.writable,
    this.maxLength,
    this.maxItems,
    required this.sinceApiVersion,
  });

  final String key;
  final RosePrefType type;
  final RosePrefScope scope;
  final bool writable;
  final int? maxLength;
  final int? maxItems;
  final String sinceApiVersion;
}

/// 一条宿主偏好在当前作用域下的带版本快照。
final class RosePrefEntry {
  const RosePrefEntry({
    required this.key,
    required this.scope,
    required this.scopeId,
    required this.value,
    required this.revision,
    required this.updatedAtMs,
    required this.origin,
  });

  final String key;
  final RosePrefScope scope;

  /// `global` 作用域恒为 `'global'`；`account` 作用域为当前账号的稳定非敏感摘要。
  final String scopeId;

  /// 当前值；类型严格匹配 [RosePrefDescriptor.type]。
  final Object? value;

  /// 该 `(scopeId, key)` 的本地单调递增版本号（0 表示尚未修改过的默认值）。
  final int revision;

  /// 最近一次修改的 UTC 毫秒时间戳（未修改过时为 0）。
  final int updatedAtMs;

  /// 最近一次写入来源：`'host'` 或 `'ext:<extensionId>'`。
  final String origin;
}

/// `host.prefs.set` / `host.prefs.reset` 的写入结果。
final class RosePrefWriteResult {
  const RosePrefWriteResult({
    required this.applied,
    required this.entry,
    this.conflict = false,
  });

  final bool applied;
  final RosePrefEntry entry;
  final bool conflict;
}

/// 宿主偏好变更事件（由 `host.prefs.watch()` 推送）。
final class RosePrefChangeEvent {
  const RosePrefChangeEvent({
    required this.entry,
    required this.previousRevision,
    required this.reason,
  });

  final RosePrefEntry entry;
  final int previousRevision;

  /// `'updated'` | `'reset'` | `'scope_changed'`。
  final String reason;
}

/// 宿主内置偏好安全读写门面（自 SDK 1.3.0 起提供）。
///
/// 仅开放宿主白名单内的非敏感偏好键，绝不暴露账号密码、登录凭据或文件系统。
abstract interface class PrefsHost {
  /// 返回当前宿主支持、且本扩展在 `contributes.prefs` 声明了访问权限的键描述符。
  List<RosePrefDescriptor> catalog();

  /// 当前登录账号的稳定非敏感作用域标识；未登录或游客态时为 `null`。
  String? get currentAccountScopeId;

  /// 读取单个已声明的偏好键（需要 `prefs.read`）。
  Future<RosePrefEntry> get(String key);

  /// 批量读取已声明的偏好键快照（需要 `prefs.read`）；[keys] 为空时返回全部可用键。
  Future<Map<String, RosePrefEntry>> snapshot({List<String>? keys});

  /// 写入单个已声明的偏好键并立即在宿主原生功能中生效（需要 `prefs.write`）。
  /// 传入 [expectedRevision] 时执行乐观锁校验，冲突时不覆盖并返回最新快照。
  Future<RosePrefWriteResult> set(
    String key,
    Object? value, {
    int? expectedRevision,
  });

  /// 将单个已声明的偏好键恢复为宿主默认值（需要 `prefs.write`）。
  Future<RosePrefWriteResult> reset(
    String key, {
    int? expectedRevision,
  });

  /// 订阅已声明偏好键的变更与账号作用域切换（需要 `prefs.read`）。
  Stream<RosePrefChangeEvent> watch({List<String>? keys});
}
