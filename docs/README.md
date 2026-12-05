# KoiROSE 插件开发文档

欢迎阅读 **KoiROSE** 官方扩展（插件）开发文档。KoiROSE 扩展使用 **Dart** 与 **Flutter** 编写，通过 `rose_ext` SDK（当前宿主 API `1.1.0`）接入宿主能力，经 `rosex` CLI 编译为 `.rosex` 字节码包，在 **Windows、macOS、Android、iOS** 四个平台上开箱即用、行为一致。

## 文档导航

| 文档 | 内容概览 |
| --- | --- |
| [快速上手](getting-started.md) | 开发环境准备、使用 `rosex new` 创建模板、编译 `.rosex` 及本地侧载调试 |
| [清单、权限与声明式设置](manifest-and-settings.md) | `manifest.json` 完整字段（含 `locales`）、17 项权限与沙箱红线、8 种零代码声明式设置项 |
| [SDK API 与 UI 组件参考](api-reference.md) | `RosePlugin` / `RoseContext`、6 条管线、10 类 UI 插槽、11 大宿主门面（含 `host.privacy`）及 `rose_ext/ui.dart` 组件库 |
| [打包、签名与订阅源发布](packaging-and-sources.md) | `.rosex` 包结构、Ed25519 密钥对生成、静态订阅源 `index.json` 制作、`#key=` 验签与安全升级约束 |

## 核心设计模型

KoiROSE 扩展系统围绕三个核心原语与沙箱隔离模型构建：

1. **管线（Pipelines）**：在消息收发、事件流、渲染解析、系统通知和原始协议帧的关键路径上注册有序处理器。
2. **插槽（Slots）**：向命令面板、消息菜单、输入栏工具格、消息气泡、设置页、主空间、浮层、快捷键、手势说明及多语言包注入界面与交互扩展；支持经 `ui.decorate` 授权后包裹或替换声明的具名界面位置。
3. **宿主门面（RoseHost）**：受声明权限和速率限制保护的沙箱接口，涵盖房间、消息、媒体点播、用户资料、白名单 HTTPS 网络、加密、私有存储、UI 弹窗、国际化与只读隐私偏好（`host.privacy`）能力。

> 所有通过 `RoseContext` 注册的管线、插槽、流订阅与定时器，都会在扩展停用、卸载或激活失败时立即回收，并撤销宿主门面访问权限。

## 官方示例与参考源码

| 模块 | 路径 / 仓库 | 重点演示 |
| --- | --- | --- |
| 关键词高亮（`example.highlight`） | [`examples/extensions/keyword_highlight/`](../examples/extensions/keyword_highlight/) | 声明式设置、事件管线、消息气泡包裹、消息菜单、命令与快捷键 |
| 翻译（`imw.translator`） | [`extensions/translator/`](../extensions/translator/) | 消息菜单动作、自定义设置页、白名单网络请求、`host.privacy` 隐私开关读取与多语言包贡献（`Slots.locales`） |
| 快捷便签（`imw.quick-notes`） | [`extensions/quick_notes/`](../extensions/quick_notes/) | 输入框工具格内嵌面板（`Slots.composerTools`）与本地私有存储 |
| 协议终端（`devtools.protocol-terminal`） | [`extensions/protocol_terminal/`](../extensions/protocol_terminal/) | 原始收发协议帧管线（`wireIn` / `wireOut`）与 `host.wire.send` |
| 点歌台（`imw.media-station`） | [KoiROSE-Open-Source/KoiROSE-Media-Station](https://github.com/KoiROSE-Open-Source/KoiROSE-Media-Station) | 完整中大型扩展：`ui.decorate` 替换点播弹窗、多数据源解析、批量点播、云端加密同步、三语清单与单元测试 |
