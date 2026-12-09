# SDK 1.3 · 宿主内置偏好安全读写（`host.prefs`）

自 **`RoseHost.apiVersion == '1.3.0'`** 起，KoiROSE 通过 `ctx.host.prefs`（`PrefsHost`）向扩展提供**白名单受控、跨平台一致、支持版本号与乐观锁、按账号作用域隔离**的宿主内置偏好读写能力。

该能力主要面向多端配置同步类扩展（如在 Windows、Android、macOS、iOS、Linux 之间同步聊天欢迎文案等宿主原生偏好），同时严格守住安全红线：**不暴露任何账号密码、登录凭据、私聊记录、设备指纹或宿主磁盘文件系统**。

---

## 1. 清单声明与授权

扩展必须同时在 `manifest.json` 中声明 **SDK 版本范围 (`^1.3.0`)**、**权限 (`prefs.read` / `prefs.write`)** 与 **精确的偏好键白名单 (`contributes.prefs`)**：

```json
{
  "id": "com.example.sync",
  "name": "配置同步",
  "version": "1.0.0",
  "api": "^1.3.0",
  "permissions": ["prefs.read", "prefs.write"],
  "contributes": {
    "prefs": ["chat.welcomeTemplate"]
  }
}
```

- 仅在 `contributes.prefs` 中声明过的键对本扩展可见且可读写；访问未声明的键会抛出 `ArgumentError`。
- 升级扩展时若 `contributes.prefs` 新增了偏好键，宿主会将其视同权限扩大，并在授权对话框中明确列出新增偏好项名称（如「欢迎进房文案」），要求用户重新确认。
- `prefs.write` 为敏感权限，受宿主速率限制（每分钟最多 30 次写入/重置；触发时抛 `RateLimitExceeded`）。

---

## 2. 首批白名单偏好键目录（SDK 1.3.0）

可通过常量类 `RosePrefKeys` 引用，避免手写字符串拼错：

| 键常量 | 键名 | 类型 | 作用域 | 约束 | 说明 |
| --- | --- | --- | --- | --- | --- |
| `RosePrefKeys.chatWelcomeTemplate` | `chat.welcomeTemplate` | `string` | `account` | 最长 500 字符，禁止控制字符（允许 `\n`） | 设置 → 聊天 → 欢迎进房文案；写入后立即生效于一键欢迎功能，按当前登录账号隔离 |

> 同步插件在启动时应先调用 `ctx.host.prefs.catalog()` 动态探测当前宿主版本支持的键集合，以保证对未来 SDK 1.3.x / 1.4 新增偏好键的向前兼容。

---

## 3. 核心接口（`PrefsHost`）

```dart
abstract interface class PrefsHost {
  /// 返回当前宿主支持、且本扩展在 contributes.prefs 声明了的键描述符。
  List<RosePrefDescriptor> catalog();

  /// 当前登录账号的稳定非敏感作用域 ID（如 "acct:<16位十六进制摘要>"）；
  /// 未登录或游客态时为 null。
  String? get currentAccountScopeId;

  /// 读取单个已声明偏好（需 prefs.read）。
  /// 读取 account 作用域键且未登录时抛 StateError。
  Future<RosePrefEntry> get(String key);

  /// 批量读取已声明偏好（需 prefs.read）；keys 为 null 时返回全部当前可用键
  /// （未登录时自动跳过 account 作用域键）。
  Future<Map<String, RosePrefEntry>> snapshot({List<String>? keys});

  /// 写入单个已声明偏好并立即在宿主原生功能中生效（需 prefs.write）。
  /// 传入 expectedRevision 时执行乐观锁校验：版本不匹配时不覆盖，
  /// 返回 RosePrefWriteResult(applied: false, conflict: true, entry: 最新快照)。
  Future<RosePrefWriteResult> set(
    String key,
    Object? value, {
    int? expectedRevision,
  });

  /// 恢复宿主默认值（需 prefs.write），同样支持 expectedRevision 乐观锁。
  Future<RosePrefWriteResult> reset(
    String key, {
    int? expectedRevision,
  });

  /// 订阅已声明偏好键的变更与账号作用域切换（需 prefs.read）。
  Stream<RosePrefChangeEvent> watch({List<String>? keys});
}
```

### 数据模型要点

- **`RosePrefEntry`**：包含 `key`、`scope`（`RosePrefScope.global` / `account`）、`scopeId`、`value`、`revision`（本地单调递增版本号，`0` 表示尚未修改过的默认值）、`updatedAtMs`（UTC 毫秒时间戳）、`origin`（最近一次写入来源：`'host'` 表示用户在宿主设置页修改，`'ext:<extensionId>'` 表示某个扩展写入）。
- **`RosePrefWriteResult`**：包含 `applied`、`conflict` 与写入后的最新 `entry`。若写入值与当前值完全一致（幂等写入），`applied == true` 且不会递增 `revision` 或重复推送变更事件。
- **`RosePrefChangeEvent`**：包含最新 `entry`、`previousRevision` 与 `reason`（`'updated'` | `'reset'` | `'scope_changed'`）。

---

## 4. 同步插件最佳实践（防回环 + CAS + 账号隔离）

```dart
import 'package:rose_ext/rose_ext.dart';

class MySyncPlugin implements RosePlugin {
  @override
  PluginManifest get manifest => const PluginManifest(
        id: 'com.example.sync',
        name: '配置同步',
        version: '1.0.0',
        api: '^1.3.0',
        permissions: [RosePermission.prefsRead, RosePermission.prefsWrite],
        contributes: PluginContributes(
          prefs: [RosePrefKeys.chatWelcomeTemplate],
        ),
      );

  @override
  void activate(RoseContext ctx) {
    final supported = {for (final d in ctx.host.prefs.catalog()) d.key};
    if (!supported.contains(RosePrefKeys.chatWelcomeTemplate)) return;

    // 1. 监听本地变更与账号切换：忽略自己写入引发的回环事件
    ctx.listen(ctx.host.prefs.watch(), (evt) {
      if (evt.reason == 'scope_changed') {
        // 切换了账号：按 evt.entry.scopeId 重新拉取远端配置
        _pullForScope(ctx, evt.entry.scopeId);
        return;
      }
      if (evt.entry.origin == 'ext:${manifest.id}') return; // 防回环
      _pushToRemote(evt.entry);
    });
  }

  Future<void> applyRemoteTemplate(
    RoseContext ctx,
    String remoteValue,
  ) async {
    final local = await ctx.host.prefs.get(RosePrefKeys.chatWelcomeTemplate);
    if (local.value == remoteValue) return;

    // 2. 使用 expectedRevision 乐观锁避免覆盖用户刚在设置页做出的编辑
    final res = await ctx.host.prefs.set(
      RosePrefKeys.chatWelcomeTemplate,
      remoteValue,
      expectedRevision: local.revision,
    );
    if (res.conflict) {
      // 冲突：res.entry 已包含最新本地快照，交由同步层做合并或上报
      _handleConflict(res.entry, remoteValue);
    }
  }

  void _pullForScope(RoseContext ctx, String scopeId) {}
  void _pushToRemote(RosePrefEntry entry) {}
  void _handleConflict(RosePrefEntry latest, String remoteValue) {}
}
```
