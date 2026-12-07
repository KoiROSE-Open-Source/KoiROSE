# 备注（示例扩展）

`example.user_notes` 给其他用户起一个只在本机显示的备注名，并记一句笔记。它是 SDK 1.2 钩子写法的最小完整示例，[`authoring.md`](../../../docs/extensions/authoring.md) 第 2 节逐步讲解了它的写法。

## 用到的钩子

| 钩子 | 作用 | 权限 |
| --- | --- | --- |
| `look.user` | 有备注名时换掉显示的名字，并置 `isAlias: true`，宿主据此在名字旁显示备注标记、悬停或长按时给出原昵称与 uid | `ui.decorate` |
| `menu.user` | 在用户菜单末尾追加“设置备注”（有备注时为“修改备注”）与“清除备注”；对自己不追加 | 无（只追加） |
| `list.profileSections` | 有笔记时在资料页“资料”标签里加一张“我的笔记”卡片 | 无 |

备注存在扩展私有存储里，键为 `alias:<uid>` 与 `memo:<uid>`。保存或清除后调用：

```dart
ctx.invalidate(Hooks.userLook, [uid]);   // 只让这个用户的显示重算
ctx.invalidate(Hooks.profileSections);   // 让打开着的资料页重建
```

## 几点说明

- 别名只在本机显示。发出的消息、提及与事件投影始终使用原昵称；`host.user.search` 同时匹配别名与原昵称，结果仍是原昵称。
- `look.user` 的中间件写成 `(RoseUser user, next)`：`RoseUser` 是 1.1 的类型，在字节码里调用它的方法要写明参数类型，见 authoring.md 第 4 节。
- 编辑框用 `host.ui.showModal` 打开，宿主会在标题旁标注“来自扩展「备注」”。

## 编译与安装

```bash
dart run tool/rosex.dart build examples/extensions/user_notes
```

产物在 `examples/extensions/user_notes/build/example.user_notes-1.0.0.rosex`，在“设置 › 扩展 › 已安装 › 从文件安装”里选择它。停用后名字、菜单项与资料卡全部恢复原样，备注数据保留在扩展存储里，卸载时可选择清除。

测试：`test/ext/runtime/examples_1_2_test.dart`。
