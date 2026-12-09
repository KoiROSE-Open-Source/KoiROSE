# KoiROSE 插件开发文档

欢迎阅读 **KoiROSE** 官方扩展（插件）开发文档。KoiROSE 扩展使用 **Dart** 与 **Flutter** 编写，通过 `rose_ext` SDK（当前宿主 API **`1.3.0`**）接入宿主能力，经 `rosex` CLI 编译为 `.rosex` 字节码包，在 **Windows、macOS、Linux、Android、iOS** 五个平台上开箱即用、行为一致。

## 文档导航

| 文档 | 内容概览 |
| --- | --- |
| [快速上手](getting-started.md) | 开发环境准备、使用 `rosex new` 创建模板、编译 `.rosex` 及本地侧载调试 |
| [清单、权限与声明式设置](manifest-and-settings.md) | `manifest.json` 完整字段（含 `contributes.hooks`、`contributes.prefs`、`locales`、`assets/` 限制）、21 项权限与沙箱红线、8 种零代码声明式设置项 |
| [SDK 1.2 钩子与平台层](hooks-and-platform.md) | `ctx.hook` / `ctx.tune` / `ctx.invalidate` / `ctx.assets`、应用内外观与菜单钩子、跨平台系统集成与 12 项平台参数、114 个语义图标 ID |
| [SDK 1.3 宿主偏好安全读写（`host.prefs`）](host-preferences.md) | 白名单宿主偏好键读写与即时生效、账号作用域隔离、乐观锁（`expectedRevision`）、防回环（`origin`）与变更订阅 |
| [SDK API 与 UI 组件参考](api-reference.md) | `RosePlugin` / `RoseContext`、6 条管线、10 类 UI 插槽、15 大宿主门面及 `rose_ext/ui.dart` 组件库 |
| [打包、签名与订阅源发布](packaging-and-sources.md) | `.rosex` 包结构与 `assets/` 校验、Ed25519 密钥对生成、静态订阅源 `index.json` 制作、`#key=` 验签与安全升级约束 |

## 核心设计模型

KoiROSE 扩展系统围绕四组原语与沙箱隔离模型构建：

1. **钩子（Hooks，SDK 1.2 推荐主线）**：通过统一的中间件接口 `ctx.hook` / `ctx.tune` 参与宿主任意开放点——从用户昵称/备注、语义图标、主题色、上下文菜单、资料页卡片/标签，到通知外观、正在播放、托盘菜单、应用角标、深链与各平台原生参数。
2. **管线（Pipelines）**：在消息收发、事件流、渲染解析、系统通知和原始协议帧的关键路径上注册有序处理器。
3. **插槽（Slots）**：向命令面板、消息菜单、输入栏工具格、消息气泡、设置页、主空间、浮层、快捷键、手势说明及多语言包注入界面与交互扩展。
4. **宿主门面（RoseHost）**：受声明权限和速率限制保护的沙箱接口，涵盖房间、消息、媒体点播、用户资料与搜索、白名单 HTTPS 网络、加密、私有存储、UI 弹窗、国际化、只读隐私偏好（`host.privacy`）、白名单宿主偏好安全读写（`host.prefs`，SDK 1.3）、钩子目录（`host.hooks`）、设备信息（`host.device`）与系统操作（`host.system`）。

> 所有通过 `RoseContext` 注册的钩子、管线、插槽、流订阅、屏幕常亮句柄与定时器，都会在扩展停用、卸载或激活失败时立即回收，并撤销宿主门面访问权限。

## 官方示例与参考源码

| 模块 | 路径 / 仓库 | 重点演示 |
| --- | --- | --- |
| 用户备注（`example.user_notes`） | [`examples/extensions/user_notes/`](../examples/extensions/user_notes/) | SDK 1.2：`look.user` 别名、`menu.user` 菜单追加、`list.profileSections` 与按键缓存失效 `ctx.invalidate` |
| 图标主题（`example.icon_theme`） | [`examples/extensions/icon_theme/`](../examples/extensions/icon_theme/) | SDK 1.2：`assets/` 打包字体、`look.icon` 语义图标替换与 `look.theme` 默认种子色 |
| 机型适配（`example.device_fixes`） | [`examples/extensions/device_fixes/`](../examples/extensions/device_fixes/) | SDK 1.2：`host.device` 识别 ROM、可选钩子 `?`、`ctx.tune` 调整通知栏参数与 `service.nowPlaying` |
| 关键词高亮（`example.highlight`） | [`examples/extensions/keyword_highlight/`](../examples/extensions/keyword_highlight/) | 声明式设置、事件管线、消息气泡包裹、消息菜单、命令与快捷键 |
| 翻译（`imw.translator`） | [`extensions/translator/`](../extensions/translator/) | 消息菜单动作、自定义设置页、白名单网络请求、`host.privacy` 隐私开关读取与多语言包贡献（`Slots.locales`） |
| 快捷便签（`imw.quick-notes`） | [`extensions/quick_notes/`](../extensions/quick_notes/) | 输入框工具格内嵌面板（`Slots.composerTools`）与本地私有存储 |
| 协议终端（`devtools.protocol-terminal`） | [`extensions/protocol_terminal/`](../extensions/protocol_terminal/) | 原始收发协议帧管线（`wireIn` / `wireOut`）与 `host.wire.send` |
| 点歌台（`imw.media-station`） | [KoiROSE-Open-Source/KoiROSE-Media-Station](https://github.com/KoiROSE-Open-Source/KoiROSE-Media-Station) | 完整中大型扩展：`ui.decorate` 替换点播弹窗、多数据源解析、批量点播、云端加密同步、三语清单与单元测试 |
