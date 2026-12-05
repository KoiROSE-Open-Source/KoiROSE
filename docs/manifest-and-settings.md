# 清单、权限与声明式设置

每个扩展根目录必须包含一个 `manifest.json` 文件，用于声明扩展元信息、所需权限、允许访问的网络域名、多语言清单文案及宿主自动渲染的声明式设置页。

---

## 1. `manifest.json` 字段规范

```json
{
  "id": "example.highlight",
  "name": "关键词高亮",
  "version": "0.5.0",
  "api": "^1.0.0",
  "description": "命中关键词的消息加底色，并可自动回复预设内容。",
  "author": "示例作者",
  "homepage": "https://example.org/highlight",
  "icon": "highlight",
  "entry": "plugin.evc",
  "platforms": null,
  "permissions": ["message.read", "message.render", "message.send", "notify"],
  "netHosts": [],
  "contributes": {
    "pipelines": ["event"],
    "slots": ["message.body", "palette.commands", "message.actions", "shortcuts"],
    "commands": ["添加关键词", "暂停高亮"]
  },
  "settings": [],
  "locales": {
    "en_US": {
      "关键词高亮": "Keyword Highlight"
    }
  }
}
```

| 字段 | 必填 | 类型 | 说明 |
| --- | --- | --- | --- |
| `id` | 是 | `string` | 反向域名风格唯一标识（`^[a-z0-9]+([._-][a-z0-9]+)+$`），不可使用保留前缀 `iirose.` |
| `name` | 是 | `string` | 扩展显示名称 |
| `version` | 是 | `string` | 语义化版本号（如 `1.0.0`） |
| `api` | 是 | `string` | 兼容的宿主 SDK 版本范围（如 `^1.0.0`；使用 `host.privacy` 需 `^1.1.0`） |
| `description` | 否 | `string` | 扩展简介 |
| `author` | 否 | `string` | 作者名称 |
| `homepage` | 否 | `string` | 项目主页 URL（仅允许 `http` / `https`） |
| `icon` | 否 | `string` | 图标名称，对应 `RoseIcons` 内置名称（如 `music_note`、`translate`、`terminal`） |
| `entry` | 否 | `string` | 字节码入口路径，默认 `plugin.evc` |
| `platforms` | 否 | `string[] \| null` | 限制运行平台（`windows` / `macos` / `android` / `ios`），`null` 表示全平台 |
| `permissions` | 否 | `string[]` | 申请的权限键列表，安装与新增权限升级时必须经用户明确授权 |
| `netHosts` | 否 | `string[]` | 当包含 `net` 权限时必须声明的允许访问域名白名单（支持精确主机与 `*.domain.com`，通配符主机在授权框中会醒目提示） |
| `contributes` | 否 | `object` | `pipelines`、`slots`、`commands` 声明摘要。其中调用 `ctx.slots.wrap` / `replace` 的具名位置**必须**列在 `contributes.slots` 中 |
| `settings` | 否 | `object[]` | 声明式设置项数组，宿主自动按统一视觉规范渲染设置页 |
| `locales` | 否 | `object` | 可选的多语言映射（`localeCode -> { 原文: 译文 }`），用于在扩展未启用或发现页预览时本地化名称、简介、命令和设置项 |

---

## 2. 权限模型与安全红线

未声明权限而调用对应门面或管线会抛出 `PermissionDenied`（不计入多次出错自动停用阈值；但若在 `activate` 阶段未捕获导致激活失败，扩展状态会标记为「启动失败」并在详情页运行状况中展示缺失的权限）。高敏感权限在安装授权框中会以警示色高亮提示。

| 权限键 | 敏感 | 能力范围与限制 |
| --- | --- | --- |
| `room.read` | 否 | 读取当前房间信息、成员列表、连接状态；订阅 `connection.phase` / `room.*` 事件 |
| `message.read` | 否 | 读取近期公聊/私聊消息；订阅 `message.*` / `danmaku` 事件 |
| `message.send` | **是** | 发送公聊与私聊消息；受宿主速率限制（每分钟最多 6 条） |
| `message.intercept` | **是** | 注册 `message.send` 管线，在消息发送前改写或拦截 |
| `message.render` | 否 | 注册 `message.parse` 管线与 `Slots.messageBody` 装饰消息气泡 |
| `media.read` | 否 | 读取当前播放媒体与待播队列；订阅 `media.*` 事件 |
| `media.request` | 否 | 点播媒体、批量点播及直链探测（`host.media.probe`；探测同样受 `net` + `netHosts` 约束，仅放行 HTTPS 且禁止私网） |
| `media.control` | **是** | 切歌、调整播放进度、移出队列与刷新队列 |
| `user.read` | 否 | 读取自己与在线用户的公开资料（不含任何凭据或设备指纹） |
| `net` | 否 | 通过 `host.net` 发起 HTTPS 请求；仅允许访问 `netHosts` 白名单域名，禁止回环/私网地址，单次响应体上限 8 MB。扩展界面里的网络图片（`RoseCachedImage`、`Image.network`）同样受该白名单约束 |
| `notify` | 否 | 发送系统通知（遵循免打扰与限流）及订阅 `notification` 管线 |
| `clipboard.write` | 否 | 通过 `host.ui.copyText` 写入系统剪贴板 |
| `clipboard.read` | 否 | 通过 `host.ui.readClipboardText` 读取剪贴板，仅限宿主刚将用户交互（命令、消息菜单项、工具格条目）交给扩展后的短暂窗口内调用 |
| `wire.read` | **是** | 订阅 `wireIn` / `wireOut` 观察原始协议帧（登录帧 `*` 永不进入管线） |
| `wire.write` | **是** | 通过 `host.wire.send` 发送原始协议帧（以 `*` 开头的登录帧一律拒绝；安装含 `wire.write` 的扩展需额外勾选风险确认） |
| `event.intercept` | **是** | 在 `event` 管线中改写或丢弃收到的事件；未持有该权限时 `event` 处理器仅作只读观察，返回值被忽略 |
| `ui.decorate` | **是** | 调用 `ctx.slots.wrap` / `ctx.slots.replace` 包裹或替换宿主界面位置（位置名必须写在 `contributes.slots` 中），以及向 `Slots.overlay` 添加全局叠层 |

### 安全沙箱与稳定性约束
- **凭据隔离**：扩展永远无法获取用户密码、已保存账号凭据、房间密码、应用锁哈希或设备指纹。
- **解释器禁调检查（加载时即拒绝）**：
  - 禁止调用 `dart:io` 与 `dart:isolate`，网络与存储必须经 `ctx.host`。
  - 禁止改动宿主页面栈：`Navigator` 仅允许在自建弹窗中调用 `pop` / `maybePop` / `canPop`；展示弹窗或面板请使用 `ctx.host.ui.showModal` / `showPanel`（弹窗标题栏会由宿主统一标注扩展来源）。
  - 禁止修改 Flutter / `dart:ui` 全局静态 setter。
  - `FocusNode` / `FocusScopeNode` 禁止设置 `onKey` / `onKeyEvent`，且不可访问通往宿主焦点树的 `parent`、`ancestors`、`children`、`enclosingScope`、`context` 等成员；需要打开即聚焦请优先使用 `autofocus: true`。
- **语言包保护**：`Slots.locales` 只能新增宿主尚未内置的词条或新语言；试图覆盖宿主内置文案的词条会被自动忽略并在运行状况中记录提示。
- **生命周期与崩溃恢复**：
  - `activate(ctx)` 超过 **5 秒**未完成会超时失败并完整回收已注册项及解释器；第三方扩展在应用启动后按序后台激活，不阻塞首帧。
  - 扩展停用、卸载或自动停用后，其 `Timer` 全部取消，宿主门面立即失效（残留回调再调用门面会抛 `StateError`）。
  - 同步管线处理器单次执行超过 **50 ms** 记为慢调用；10 分钟内累计 **20 次**慢调用或 **5 次**未捕获异常将自动停用。
  - 若同步处理器死循环导致卡死退出，宿主通过 `running-handler` 标记在下次启动时自动停用罪魁扩展；启动激活阶段崩溃会自动进入安全模式。
  - 私有存储配额（`host.storage` 的 KV 与文件合计）上限为 **32 MB**；若 `kv.json` 损坏会自动备份迁移并以空数据恢复。

---

## 3. 声明式设置项（`settings`）

推荐使用声明式设置：只需在 `manifest.json` 的 `settings` 数组中声明条目，宿主会自动渲染符合 Material Design 3 规范的配置页并持久化数值；扩展内通过 `ctx.settings.get<T>(key)` 与 `ctx.settings.changes` 读取和响应变化。

所有设置项均支持公共字段：`type`、`key`、`title`、`subtitle`（可选）、`section`（分组标题，可选）、`desktopOnly`（仅桌面端展示，可选）。

| `type` | 值类型 | 特有字段 | 示例用途 |
| --- | --- | --- | --- |
| `toggle` | `bool` | `default` | 功能开关 |
| `select` | `String` | `options: [{value, label}]`、`default` | 枚举模式切换 |
| `text` | `String` | `default`、`placeholder`、`secret`（密文输入）、`maxLength` | 文本或令牌填写 |
| `number` | `num` | `default`、`min`、`max`、`step`、`unit` | 间隔秒数 / 数值滑块 |
| `color` | `String?` | `default`（`#AARRGGBB` 或 `null`）、`allowFollowTheme` | 自定义主题或高亮色 |
| `chips` | `List<String>` | `default`、`maxItems`、`addLabel` | 关键词或标签列表 |
| `shortcut` | `String?` | `command`（关联命令 ID）、`default`（如 `"Ctrl+Shift+H"`） | 桌面快捷键绑定 |
| `action` | 无持久化值 | `command`（关联命令 ID）、`buttonLabel`、`destructive` | 触发登录、同步或清空等操作按钮 |

> 运行时可使用 `ctx.settings.describe(key, subtitle: ..., buttonLabel: ...)` 动态更新 `action` 设置项的副标题与按钮文案（例如展示当前已登录账号状态）。

### 示例片段

```json
"settings": [
  {
    "type": "toggle",
    "key": "enabled",
    "section": "常规",
    "title": "启用自动处理",
    "default": true
  },
  {
    "type": "number",
    "key": "intervalSec",
    "section": "常规",
    "title": "批量间隔",
    "min": 1,
    "max": 10,
    "step": 1,
    "unit": "秒",
    "default": 2
  },
  {
    "type": "select",
    "key": "mode",
    "section": "常规",
    "title": "工作模式",
    "options": [
      { "value": "compact", "label": "紧凑" },
      { "value": "full", "label": "完整" }
    ],
    "default": "compact"
  },
  {
    "type": "action",
    "key": "clearCache",
    "section": "维护",
    "title": "清理扩展数据",
    "command": "my_ext.clear",
    "buttonLabel": "清理",
    "destructive": true
  }
]
```
