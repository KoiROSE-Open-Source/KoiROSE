# 关键词高亮（示例扩展）

`example.highlight` 是 IIROSE 客户端扩展系统的完整范例，展示了第三方 `.rosex` 扩展如何组合使用事件管线、界面位置、宿主门面与声明式设置。

## 包含的能力

- **事件管线**：订阅 `message.public` 与 `message.private` 事件，命中关键词时统计次数，并按需发送系统通知或公聊自动回复（默认关闭）。
- **界面位置**：
  - `message.body`：为命中的消息气泡添加高亮底色与可选加粗昵称。
  - `palette.commands`：注册“添加关键词”和“暂停高亮”两条命令。
  - `message.actions`：在消息菜单中提供“把选中的词加入关键词”。
  - `shortcuts`：注册桌面端全局快捷键 `Ctrl+Shift+H` 暂停/恢复高亮。
- **宿主门面**：`host.storage`、`host.ui.toast`、`host.ui.notify`、`host.ui.showModal`、`host.message.sendPublic`。
- **声明式设置**：完整声明 `chips`、`select`、`color`、`toggle`、`shortcut` 共 7 项设置，由宿主自动渲染至“设置 › 扩展设置 › 关键词高亮”。

## 编译与安装

在仓库根目录运行：

```bash
dart run tool/rosex.dart build examples/extensions/keyword_highlight
```

产物位于 `examples/extensions/keyword_highlight/build/example.highlight-0.5.0.rosex`。打开应用的 **设置 › 扩展 › 已安装 › 从文件安装** 选择该文件即可安装并立即生效；停用后所有效果与入口完全移除。

详细开发说明请参阅仓库文档 [`docs/extensions/authoring.md`](../../../docs/extensions/authoring.md)。
