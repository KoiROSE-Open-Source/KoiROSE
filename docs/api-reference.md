# SDK API 与 UI 组件参考（`rose_ext`）

在扩展代码中导入核心接口与宿主组件库：

```dart
import 'package:rose_ext/rose_ext.dart';
import 'package:rose_ext/ui.dart';
```

当前宿主公开接口版本为 **`RoseHost.apiVersion == '1.1.0'`**（向后兼容声明 `^1.0.0` 的扩展；使用 `host.privacy` 请在 `manifest.json` 中声明 `"api": "^1.1.0"`）。

---

## 1. 生命周期与上下文（`RosePlugin` & `RoseContext`）

```dart
abstract interface class RosePlugin {
  PluginManifest get manifest;
  FutureOr<void> activate(RoseContext ctx);
}
```

`activate(RoseContext ctx)` 应在 **5 秒**内尽快完成管线与插槽注册，不要在激活阶段阻塞等待网络请求。`ctx` 提供：

- `ctx.host`：带权限校验、租约隔离与速率限制的宿主门面
- `ctx.pipelines`：六条数据处理管线
- `ctx.slots`：十类 UI 与功能插槽注册表
- `ctx.settings`：声明式设置的读写、监听与导入/导出
- `ctx.own(disposable)` / `ctx.every(period, tick)` / `ctx.listen(stream, onData)`：托管资源，停用时自动释放
- `ctx.log(message, level: ...)`：写入扩展日志

---

## 2. 六条管线（`ctx.pipelines`）

管线按 `order` 从小到大依次执行；处理器返回 `null` 表示吞掉/拦截当前数据，原样返回表示放行。

| 方法 | 所需权限 | 异步 | 说明 |
| --- | --- | --- | --- |
| `wireIn(prefixes, handler)` | `wire.read` | 否 | 原始入站协议帧（`prefixes` 非空前缀过滤；登录帧不经过） |
| `wireOut(prefixes, handler)` | `wire.read` | 否 | 原始出站协议帧（`prefixes` 非空前缀过滤；登录帧不经过） |
| `event(types, handler)` | 按事件类型（改写/丢弃需额外持有 `event.intercept`） | 否 | 订阅宿主稳定事件投影（`RoseEvent`）；未持有 `event.intercept` 时返回值被忽略，仅作只读观察 |
| `messageSend(handler)` | `message.intercept` | **是**（3s 超时） | 用户发送消息前改写或拦截（`OutgoingMessage`） |
| `messageParse(handler)` | `message.render` | 否 | 消息解析后、渲染前修改内容（`RoseMessageContent`） |
| `notification(handler)` | `notify` | 否 | 系统通知弹出前改写或拦截（`RoseNotification`） |

### 内置事件类型（`RoseEventTypes`）

| 常量 | 键名 | 所需权限 |
| --- | --- | --- |
| `connectionPhase` | `connection.phase` | `room.read` |
| `roomEntered` | `room.entered` | `room.read` |
| `roomUserJoined` | `room.user.joined` | `room.read` |
| `roomUserLeft` | `room.user.left` | `room.read` |
| `messagePublic` | `message.public` | `message.read` |
| `messagePrivate` | `message.private` | `message.read` |
| `messageRevoked` | `message.revoked` | `message.read` |
| `mediaChanged` | `media.changed` | `media.read` |
| `mediaQueue` | `media.queue` | `media.read` |
| `danmaku` | `danmaku` | `message.read` |

---

## 3. 界面与功能插槽（`ctx.slots`）

除 `ctx.slots.add(Slots.xxx, ...)` 追加带类型条目外，还支持 `ctx.slots.wrap(slotName, ...)` 包裹和 `ctx.slots.replace(slotName, ...)` 替换具名界面位置（例如点歌台使用 `ctx.slots.replace('media.request.dialog', ...)` 接管点播弹窗）。

> **权限与清单要求**：调用 `wrap` / `replace` 必须同时满足两项条件——已获授予 **`ui.decorate`** 权限，且该 `slotName` 已声明在 `manifest.json` 的 `contributes.slots` 中；向 `Slots.overlay` 添加浮层同样需要 `ui.decorate` 权限。

| 插槽键 | 贡献类型 | 说明 |
| --- | --- | --- |
| `Slots.paletteCommands` | `RoseCommand` | 命令面板条目（可关联 `shortcut` 与 `action` 设置项；点击执行时宿主自动授予短暂用户手势豁免） |
| `Slots.messageActions` | `MessageActionContribution` | 消息右键/长按操作菜单项（执行时授予用户手势豁免） |
| `Slots.composerTools` | `ComposerToolContribution` | 输入框工具格条目，支持点击动作（执行时授予用户手势豁免）或内嵌工具面板（含 `ComposerHandle`） |
| `Slots.messageBody` | `MessageBodyContribution` | 包裹或装饰消息气泡（需 `message.render` 权限） |
| `Slots.settingsPages` | `SettingsPageContribution` | 在扩展设置中注册完全自定义设置页 |
| `Slots.spaces` | `SpaceContribution` | 向左侧主导航栏注册独立空间页 |
| `Slots.overlay` | `OverlayContribution` | 在应用根 `Stack` 注册全局浮层（需 `ui.decorate` 权限） |
| `Slots.shortcuts` | `ShortcutContribution` | 注册桌面端全局快捷键（自动出现在「设置 → 快捷键与手势」） |
| `Slots.gestures` | `GestureContribution` | 注册扩展手势说明（自动出现在「设置 → 快捷键与手势」） |
| `Slots.locales` | `LocalePackContribution` | 新增界面语言（如 `ja_JP`），或为内置语言补充扩展专有词条（**不可覆盖宿主内置文案**，冲突词条会被自动过滤） |

---

## 4. 宿主门面（`ctx.host`）

| 门面 | 常用方法与属性 |
| --- | --- |
| `host.room` | `current`、`members`、`connectionPhase`、`changes` |
| `host.message` | `sendPublic(text)`、`sendPrivate(peerUid, text)`、`recentPublic({limit})`、`recentPrivate(peerUid, {limit})` |
| `host.media` | `current`、`queue`、`currentChanges`、`canRequest`、`request(r)`、`requestBilibili(...)`、`requestYoutube(...)`、`requestLink(url)`、`probe(url)`（受 `net` + `netHosts` 约束）、`requestBatch(...)`、`seekRelative/Absolute`、`cutCurrent()`、`removeFromQueue(key)`、`refreshQueue()` |
| `host.user` | `self`、`byUid(uid)` |
| `host.net` | `get` / `post` / `head` / `put` / `delete`（受 `net` 权限与 `netHosts` 白名单保护，禁止私网/回环） |
| `host.crypto` | `randomBytes`、`md5Hex`、`sha256Hex`、`hmacSha256`、`pbkdf2Sha256`、`aesGcmEncrypt/Decrypt`、`aesCbcEncrypt/Decrypt`、`ed25519Verify`、`modPowHex`（无需权限） |
| `host.storage` | `get` / `set` / `remove` / `keys` / `changes`；文件读写 `readFile` / `writeFile` / `deleteFile` / `usageBytes`（无需权限，上限 32 MB） |
| `host.ui` | `toast`、`confirm`、`showModal`、`showPanel`、`openUrl`（仅允许 `http` / `https`）、`copyText`、`readClipboardText`（需用户手势窗口）、`notify` |
| `host.wire` | `send(frame)`（需 `wire.write` 权限，拒绝 `*` 开头登录帧） |
| `host.i18n` | `localeCode`、`changes`、`tr(key, [params])`（无需权限） |
| `host.privacy` | **（自 `1.1.0` 起提供，只读、无需权限）** `allowPublicTranslationFallback`、`allowPublicTranslationFallbackChanges`，反映宿主「设置 → 隐私」中是否允许在官方翻译不可用时回退第三方公共翻译服务 |

---

## 5. 可用 UI 组件与字节码运行时注意事项

第三方扩展运行在 `dart_eval` 字节码解释器与宿主沙箱中，请遵循以下组件与语法边界：

### 5.1 已桥接的 Flutter 基础组件
- **布局**：`Row`、`Column`、`Stack`、`Expanded`、`Flexible`、`Padding`、`SizedBox`、`Align`、`Center`、`Container`、`Spacer`、`Builder`、`LayoutBuilder`、`Wrap`、`ConstrainedBox`
- **滚动**：`ListView`（含 `.builder` / `.separated`）、`ScrollController`、`SingleChildScrollView`
- **展示**：`Text`、`Icon`、`Image`（`.network` 受 `netHosts` 约束 / `.memory`）、`ClipRRect`、`DecoratedBox`、`Divider`、`Opacity`、`BoxDecoration`、`BorderRadius`、`EdgeInsets`、`TextStyle`、`Color`
- **交互**：`GestureDetector`、`InkWell`、`TextField`、`TextEditingController`、`InputDecoration`、`FocusNode`（受沙箱约束）、`Switch`、`Slider`、`Checkbox`
- **Material**：`TextButton`、`ElevatedButton`、`FilledButton`、`OutlinedButton`、`IconButton`、`Card`、`ListTile`、`SwitchListTile`、`Chip`、`ChoiceChip`、`FilterChip`、`CircularProgressIndicator`、`LinearProgressIndicator`、`Scaffold`、`AppBar`、`SnackBar`
- **状态**：`StatefulWidget`、`StatelessWidget`、`State`、`ChangeNotifier`、`ValueNotifier`、`ValueListenableBuilder`、`ListenableBuilder`、`StreamBuilder`、`FutureBuilder`

### 5.2 宿主统一组件库（`package:rose_ext/ui.dart`）
- **主题语义色**：`RoseTheme.colorsOf(context)` 返回完整 Material 3 色板 `RoseColors`（自动适配浅色/深色、Material You 与房间/歌曲动态取色）
- **设计 Token**：`RoseSpacing`（`xs`–`xxl`）、`RoseRadii`
- **常用组件**：`RoseSectionCard`、`RoseSettingRow`、`RoseSearchField`（支持 `autofocus` 与 `focusNode`）、`RoseEmptyState`、`RoseTabBar` / `RoseTabItem`、`RoseInlineActionField`（支持 `autofocus` 与 `focusNode`）、`RoseCachedImage`（仅加载 `netHosts` 内的 HTTPS 封面/图片）、`RoseQrCode`
- **内置图标表**：请优先使用 `RoseIcons.*` 常量，确保各端发布包图标字形完整一致

### 5.3 字节码与沙箱兼容性提示
- 禁止引用 `dart:io`、`dart:isolate`、`Navigator.push*` 及 Flutter 全局静态 setter，包含此类调用的字节码在加载阶段会被直接拒绝。
- `FocusNode` 不可设置 `onKey` / `onKeyEvent` 或向上遍历宿主焦点树；需要在对话框或页签打开时自动聚焦，直接给 `RoseSearchField` / `RoseInlineActionField` / `TextField` 传入 `autofocus: true` 即可。
- 避免在 `lib/` 中使用过于复杂的 Dart 3 pattern matching 或深层泛型类型推断，建议显式标注集合与回调参数类型。
- 耗时加解密请使用 `ctx.host.crypto`，HTTP 请求请使用 `ctx.host.net`，不要在 `build()` 或同步管线里执行重计算。
