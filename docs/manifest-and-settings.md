# 清单、权限与声明式设置

每个扩展根目录必须包含一个 `manifest.json` 文件，用于声明扩展元信息、所需权限、允许访问的网络域名及宿主自动渲染的声明式设置页。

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
  "settings": []
}
```

| 字段 | 必填 | 类型 | 说明 |
| --- | --- | --- | --- |
| `id` | 是 | `string` | 反向域名风格唯一标识（`^[a-z0-9]+([._-][a-z0-9]+)+$`），不可使用保留前缀 `iirose.` |
| `name` | 是 | `string` | 扩展显示名称 |
| `version` | 是 | `string` | 语义化版本号（如 `1.0.0`） |
| `api` | 是 | `string` | 兼容的宿主 SDK 版本范围（当前为 `^1.0.0`） |
| `description` | 否 | `string` | 扩展简介 |
| `author` | 否 | `string` | 作者名称 |
| `homepage` | 否 | `string` | 项目主页 URL |
| `icon` | 否 | `string` | 图标名称，对应 `RoseIcons` 内置名称（如 `music_note`、`translate`、`terminal`） |
| `entry` | 否 | `string` | 字节码入口路径，默认 `plugin.evc` |
| `platforms` | 否 | `string[] \| null` | 限制运行平台（`windows` / `macos` / `android` / `ios`），`null` 表示全平台 |
| `permissions` | 否 | `string[]` | 申请的权限键列表，安装与新增权限升级时必须经用户明确授权 |
| `netHosts` | 否 | `string[]` | 当包含 `net` 权限时必须声明的允许访问域名白名单（支持 `*.domain.com`） |
| `contributes` | 否 | `object` | 用于详情页展示的 `pipelines`、`slots`、`commands` 声明摘要 |
| `settings` | 否 | `object[]` | 声明式设置项数组，宿主自动按统一视觉规范渲染设置页 |

---

## 2. 权限模型与安全红线

未声明权限而调用对应门面或管线会抛出 `PermissionDenied`（不计入扩展错误计数）。高敏感权限在安装授权框中会以警示色高亮提示。

| 权限键 | 敏感 | 能力范围与限制 |
| --- | --- | --- |
| `room.read` | 否 | 读取当前房间信息、成员列表、连接状态；订阅 `connection.phase` / `room.*` 事件 |
| `message.read` | 否 | 读取近期公聊/私聊消息；订阅 `message.*` / `danmaku` 事件 |
| `message.send` | **是** | 发送公聊与私聊消息；受宿主速率限制（每分钟最多 6 条） |
| `message.intercept` | **是** | 注册 `message.send` 管线，在消息发送前改写或拦截 |
| `message.render` | 否 | 注册 `message.parse` 管线与 `Slots.messageBody` 装饰消息气泡 |
| `media.read` | 否 | 读取当前播放媒体与待播队列；订阅 `media.*` 事件 |
| `media.request` | 否 | 点播媒体、批量点播及直链探测（`host.media.probe`） |
| `media.control` | **是** | 切歌、调整播放进度、移出队列与刷新队列 |
| `user.read` | 否 | 读取自己与在线用户的公开资料（不含任何凭据或设备指纹） |
| `net` | 否 | 通过 `host.net` 发起 HTTPS 请求；仅允许访问 `netHosts` 白名单域名，禁止回环/私网地址，单次响应体上限 8 MB |
| `notify` | 否 | 发送系统通知（遵循免打扰与限流）及订阅 `notification` 管线 |
| `clipboard.write` | 否 | 通过 `host.ui.copyText` 写入系统剪贴板 |
| `clipboard.read` | 否 | 通过 `host.ui.readClipboardText` 读取剪贴板，仅限用户手势触发回调内调用 |
| `wire.read` | **是** | 订阅 `wireIn` / `wireOut` 观察原始协议帧（登录帧 `*` 永不进入管线） |
| `wire.write` | **是** | 通过 `host.wire.send` 发送原始协议帧（以 `*` 开头的登录帧一律拒绝） |

### 安全沙箱与稳定性约束
- 扩展永远无法获取用户密码、已保存账号凭据、应用锁哈希或设备指纹。
- 同步管线处理器单次执行超过 **50 ms** 记为慢调用；10 分钟内累计 **20 次** 慢调用或连续抛出未捕获异常时，宿主会自动停用该扩展以保护主程序稳定。
- 私有存储配额（`host.storage` 的 KV 与文件合计）上限为 **32 MB**。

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
