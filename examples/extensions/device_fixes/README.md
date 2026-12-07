# 机型修正（示例扩展）

`example.device_fixes` 按机型调整安卓通知栏的播放信息与通知重要性，示范 SDK 1.2 的参数钩子（`tune.*`）、可选钩子与 `host.device`。

“哪台设备该怎么做”的判断只写在扩展里：宿主与原生层只提供参数，原生代码里没有任何厂商或机型的分支（见 [`10-platform-channel.md`](../../../docs/extensions/10-platform-channel.md)）。参数不够用时由宿主补一个新参数，之后哪些设备要开、开成什么，仍由扩展维护，不跟应用发版。

## 规则

只有一条：华为与荣耀设备（`manufacturer` 或 `brand` 为 `HUAWEI`、`HONOR`，或 `romName` 为 `HarmonyOS`、`EMUI`、`MagicOS`）。

| 钩子 | 值 | 作用 |
| --- | --- | --- |
| `tune.android.nowPlaying.artwork` | `both` | 封面同时以位图与地址写入 |
| `tune.android.nowPlaying.displayFields` | `true` | 额外写入 `DISPLAY_TITLE` 等显示字段 |
| `tune.android.nowPlaying.unknownDuration` | `live` | 时长未知时按直播处理 |
| `tune.android.notification.importance` | `high` | 消息、互动与通话渠道以高重要性重建 |
| `service.nowPlaying` | — | 标题超过 40 个字符时截短，以省略号结尾 |

这些取值是示意。真正发布前，先在受影响的设备上复现问题，再确认是哪个参数修好的。

## 为什么在任何平台都能安装

清单里四个 `tune.android.*` 写作可选：

```json
"hooks": [
  "service.nowPlaying",
  "tune.android.nowPlaying.artwork?",
  "tune.android.nowPlaying.displayFields?",
  "tune.android.nowPlaying.unknownDuration?",
  "tune.android.notification.importance?"
]
```

- 宿主不提供可选钩子时照常安装；不提供必需钩子时拒绝安装。`service.nowPlaying` 在全部平台提供，所以写作必需。
- 可选钩子同样要在 `permissions` 里声明它需要的权限（这里是 `host.patch`）。
- 非安卓设备上 `activate` 直接返回，不参与任何钩子，运行状况里记一行“无需修正”。即使调用了，当前平台不提供的钩子也只会返回空的 `Disposable` 并记一条提示。

## 编译与安装

```bash
dart run tool/rosex.dart build examples/extensions/device_fixes
```

测试：`test/ext/runtime/examples_1_2_test.dart`（Windows、普通安卓设备、荣耀设备三种情形）。
