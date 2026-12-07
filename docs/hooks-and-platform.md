# SDK 1.2 钩子与平台层

自 **`RoseHost.apiVersion == '1.2.0'`** 起，KoiROSE 引入统一的**钩子（Hook）**与**跨平台能力层**。使用 1.2 新增钩子或门面的扩展请在 `manifest.json` 中声明 `"api": "^1.2.0"`。

> 1.0 / 1.1 的管线与带类型插槽全部原样保留，已有扩展无需修改即可继续运行。

---

## 1. 统一中间件模型（`ctx.hook` / `ctx.tune` / `ctx.invalidate`）

宿主里每一处开放点都是一个 `Hook<I, O>`（输入 `I` 计算出输出 `O`），扩展用同一个中间件接口参与：

```dart
typedef Middleware<I, O> = O Function(I input, O Function(I input) next);
```

```dart
// 1. 参与钩子（order 越大越靠外层，宿主实现永远在最内层）
ctx.hook(Hooks.userLook, (RoseUser user, next) {
  final look = next(user);
  final alias = readAlias(user.uid);
  return alias == null ? look : look.copyWith(name: alias, isAlias: true);
});

// 2. 调整平台原生参数（等价于返回常量的 hook，自动校验合法枚举值）
ctx.tune(Tunables.androidNowPlayingArtwork, 'both');

// 3. 当扩展自身数据变化时，主动失效对应键的缓存（空列表表示全量失效，限频 1 次/秒）
ctx.invalidate(Hooks.userLook, [uid]);
```

### 四种典型写法
- **改输入**：`return next(modifiedInput);`
- **改输出**：`return transform(next(input));`
- **接管**：不调用 `next`，直接返回自己的结果
- **旁观**：记录信息后 `return next(input);`

### 清单声明与可选钩子（`contributes.hooks`）
所有调用 `ctx.hook` / `ctx.tune` 的钩子名都必须写入 `manifest.json` 的 `contributes.hooks`；在钩子名末尾加 `?` 表示**可选**（当前平台或旧宿主不提供时忽略，不阻止安装）：

```json
{
  "api": "^1.2.0",
  "permissions": ["ui.decorate", "host.patch"],
  "contributes": {
    "hooks": [
      "look.user",
      "menu.user",
      "service.nowPlaying",
      "tune.android.nowPlaying.artwork?"
    ]
  }
}
```

- 必需钩子若不被宿主认识或当前平台不支持，安装时即拒绝；可选钩子（`?`）在不支持的平台上照常安装，`ctx.hook` 返回空 `Disposable` 并记一条提示。
- 运行时可用 `ctx.host.hooks.supports(hook)`、`specOf(name)`、`all` 查询当前平台实际支持的钩子目录。
- 相比旧版本新增的**需要权限且当前平台支持**的钩子会在更新时进入授权确认框（按权限分组展示宿主提供的说明）。

### 错边界、超时与缓存
- 每层中间件都包裹在独立错误边界内：同步抛错、异步超时（`service.saveFile` 2 分钟、`service.pickFile` 5 分钟，其余 `service.*` 3 秒）或返回类型不符时自动退回内侧结果并记一次错误（10 分钟 5 次自动停用）。
- `pure` 类钩子（`look.user`、`look.room`、`look.icon`、`look.theme`、`look.sound`、`look.systemBars`、`service.mediaUrl`）由宿主按键缓存，仅输入变化、注册变化或 `ctx.invalidate` 时重算，界面构建不进入字节码。

---

## 2. 扩展静态资源（`ctx.assets`）

1.2 起可直接在扩展根目录放置 `assets/`，打包进 `.rosex` 后通过 `ctx.assets` 读取：

| 方法 | 支持格式 | 单文件上限 | 说明 |
| --- | --- | --- | --- |
| `ctx.assets.image(path)` | `png`、`webp` | 512 KB，宽高均 ≤ 1024 | 供 `RoseVisual.image`、通知/托盘/应用图标使用 |
| `ctx.assets.font(path)` | `ttf`、`otf` | 4 MB | 首次调用自动注册到引擎，通过 `asset.family` 获取字体族名 |
| `ctx.assets.sound(path)` | `wav`、`m4a`、`ogg`、`caf` | 1 MB | 供 `RoseSound.asset` 使用 |
| `ctx.assets.data(path)` | 任意 | 1 MB | 如 iOS Core Haptics 的 `.ahap` 文件 |

> 所有资源均在安装时校验扩展名、体积与图片头尺寸，并计入 16 MB 总包上限；不合规时以 `invalidAsset` 拒绝安装。

---

## 3. 应用内钩子

### 3.1 外观显示（`pure`，需 `ui.decorate`）
- `Hooks.userLook`（`look.user`，`RoseUser -> UserLook`）：修改本机显示的昵称（备注 `isAlias: true`）与最多 2 个小徽标 `RoseBadge`（最多 6 字符）。别名仅本机展示，出站协议帧与 `@` 提及仍用原昵称。
- `Hooks.roomLook`（`look.room`，`RoseRoom -> RoomLook`）：修改本机房间名与徽标。
- `Hooks.icon`（`look.icon`，`RoseIconId -> RoseVisual`）：替换宿主界面中的任意语义图标（共 **114** 个 `RoseIconId`，可通过 `ctx.host.hooks.specOf('look.icon')!.keys` 获取完整列表）。支持宿主 `MaterialIcons`、扩展打包字体字形（`RoseVisual.glyph`）或图片（`RoseVisual.image`）。
- `Hooks.theme`（`look.theme`，`Brightness -> ThemeLook`）：提供默认种子色 `seed` 与全局扩展字体 `font`（用户在「设置 → 外观」手动选过的项始终优先）。
- `Hooks.sound`（`look.sound`，`SoundEvent -> RoseSound`）：自定义前台提示音（`system` / `silent` / `asset`）。

### 3.2 上下文菜单与资料页（`list`）
- **菜单钩子**：`Hooks.userMenu`（`menu.user`）、`Hooks.messageMenu`（`menu.message`）、`Hooks.roomMenu`（`menu.room`）、`Hooks.mediaMenu`（`menu.media`）及托盘 `Hooks.trayMenu`（`list.trayMenu`）。
  - 元素为 `MenuEntry(id, label, run, visual, destructive, pinned, enabled, checked)`，其中 `enabled: false` 用于置灰状态行，`checked`（`bool?`）用于在托盘/菜单栏显示勾选状态。
  - **仅追加新项无需权限**（自动加 `<扩展id>/` 前缀）；调整或移除宿主项（`host.*`）需 `ui.decorate`；宿主安全固定项（`pinned == true`，如屏蔽、治理、退出）永远不可移除或改动。
  - 未持有 `message.read` 的扩展在 `menu.message` 中只能拿到去掉正文的副本。
- **资料页钩子（无需权限）**：
  - `Hooks.profileSections`（`list.profileSections`）：向资料页「资料」标签追加卡片 `ProfileSection`。
  - `Hooks.profileTabs`（`list.profileTabs`）：向资料页末尾追加标签页 `ProfileTab`（宿主最多显示 3 个）。

### 3.3 界面区域（`ui`，需 `ui.decorate`）
`Hooks.ui(area)` 对应 12 个宿主具名区域（`SlotArgs -> Widget`），与 1.1 的 `slots.wrap` / `replace` 互通（区域名写在 `contributes.hooks` 或 `contributes.slots` 均可）：
`media.request.dialog`、`room.media.actions`、`room.playback.bar`、`room.sidebar.header`、`room.sidebar.footer`、`direct.sidebar.footer`、`profile.header`、`profile.actions`、`chat.header.actions`、`direct.header.actions`、`composer.leading`、`composer.above`。

---

## 4. 平台层钩子与 12 项原生参数

带平台限制的钩子仅在原生层如实上报支持能力时进入运行时目录；扩展不含任何原生代码。

| 钩子名 | 常量 | 模式 | 所需权限 | 支持平台 |
| --- | --- | --- | --- | --- |
| `look.systemBars` | `Hooks.systemBars` | pure | `ui.decorate` | Android、iOS |
| `look.window` | `Hooks.window` | pure | `ui.decorate` | macOS、Windows（标题、`mica`/`acrylic`/`vibrancy`、置顶） |
| `look.notification` | `Hooks.notificationLook` | pure | `system.integrate` | 全平台（按平台支持字段生效） |
| `look.appBadge` | `Hooks.appBadge` | pure | `system.integrate` | iOS、macOS、Windows |
| `look.appIcon` | `Hooks.appIcon` | pure | `system.integrate` | macOS、Windows（仅图片） |
| `look.tray` | `Hooks.tray` | pure | `system.integrate` | macOS、Windows |
| `list.trayMenu` | `Hooks.trayMenu` | list | `system.integrate`（改宿主项另需 `ui.decorate`） | macOS、Windows |
| `list.appShortcuts` | `Hooks.appShortcuts` | list | `system.integrate` | Android、iOS、macOS |
| `service.nowPlaying` | `Hooks.nowPlaying` | flow (3s) | `host.patch` | 全平台（含 Linux MPRIS） |
| `service.notification` | `Hooks.showNotification` | flow (3s) | `host.patch` | 全平台 |
| `service.openLink` | `Hooks.openLink` | flow (3s) | `host.patch` | 全平台 |
| `service.deepLink` | `Hooks.deepLink` | flow (3s) | `host.patch` | Android、iOS、macOS、Linux（`koirose://ext/<id>/...` 隔离分发） |
| `service.mediaUrl` | `Hooks.mediaUrl` | pure | `host.patch` | 全平台（按地址缓存） |
| `service.attention` | `Hooks.attention` | flow (3s) | `host.patch` | macOS、Windows、Linux |
| `service.haptic` | `Hooks.haptic` | flow (3s) | `host.patch` | Android、iOS |
| `service.saveFile` | `Hooks.saveFile` | flow (2m) | `host.patch` | 全平台 |
| `service.pickFile` | `Hooks.pickFile` | flow (5m) | `host.patch` | 全平台 |

### 12 项平台参数（`Tunables.*`，均需 `host.patch`）

| 钩子名 | `Tunables` 常量 | 可选值（首个为默认） | 说明 |
| --- | --- | --- | --- |
| `tune.android.nowPlaying.artwork` | `androidNowPlayingArtwork` | `bitmap` / `uri` / `both` | Android 媒体封面写入方式 |
| `tune.android.nowPlaying.displayFields` | `androidNowPlayingDisplayFields` | `false` / `true` | 额外写入 `DISPLAY_TITLE` / `SUBTITLE` / `ICON` |
| `tune.android.nowPlaying.unknownDuration` | `androidNowPlayingUnknownDuration` | `omit` / `zero` / `live` | 未知时长时的 `DURATION` 策略 |
| `tune.android.nowPlaying.positionSync` | `androidNowPlayingPositionSync` | `onChange` / `periodic` | `PlaybackState` 进度同步方式 |
| `tune.android.nowPlaying.style` | `androidNowPlayingStyle` | `media` / `standard` | 媒体通知样式 |
| `tune.android.nowPlaying.largeIcon` | `androidNowPlayingLargeIcon` | `false` / `true` | 媒体通知同时设置大图标 |
| `tune.android.notification.importance` | `androidNotificationImportance` | `auto` / `low` / `default` / `high` | 消息/互动/通话通知渠道重要性 |
| `tune.android.audio.focus` | `androidAudioFocus` | `pause` / `duck` / `ignore` | 失去音频焦点策略 |
| `tune.ios.audio.mixWithOthers` | `iosAudioMixWithOthers` | `false` / `true` | `AVAudioSession` 混音选项 |
| `tune.ios.audio.category` | `iosAudioCategory` | `playback` / `ambient` | `AVAudioSession` 音频类别 |
| `tune.macos.dock.showWhenHidden` | `macosDockShowWhenHidden` | `true` / `false` | 关窗后程序坞是否保留 |
| `tune.windows.tray.closeToTray` | `windowsCloseToTray` | `false` / `true` | 关闭窗口时最小化到托盘 |

---

## 5. 字节码编写注意点

- **1.2 新增模型**（`UserLook`、`MenuEntry`、`NowPlayingInfo`、`RoseIconId`、`UserMenuContext` 等）可省略回调参数类型直接调用 `copyWith` 等方法。
- **1.1 模型与核心类型**（`RoseUser`、`RoseRoom`、`RoseMedia`、`RoseMessageRef`、`RoseNotification`、`Uri`、`Duration`）在中间件参数里如需调用方法（尤其是带具名参数的 `copyWith`、`Uri.replace`），**务必显式写出参数类型**，例如 `(RoseNotification n, next)`、`(Uri uri, next)`。
- 完整可运行范例请直接参考 [`examples/extensions/user_notes/`](../examples/extensions/user_notes/)、[`examples/extensions/icon_theme/`](../examples/extensions/icon_theme/) 与 [`examples/extensions/device_fixes/`](../examples/extensions/device_fixes/)。
