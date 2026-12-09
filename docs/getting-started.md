# 快速上手

本文带你从零创建、编译并在 KoiROSE 客户端中安装运行第一个第三方扩展。

## 1. 环境准备

- **Flutter / Dart SDK**：`sdk: ^3.14.0`
- 克隆本仓库并拉取工具链依赖：

```bash
git clone https://github.com/KoiROSE-Open-Source/KoiROSE.git
cd KoiROSE
flutter pub get
```

## 2. 使用脚手架创建扩展

使用内置 `rosex` CLI 生成标准扩展目录：

```bash
dart run tool/rosex.dart new extensions/hello_world \
  --id example.hello_world \
  --name "问候助手" \
  --author "你的名字"
```

生成的目录结构：

```text
extensions/hello_world/
├── pubspec.yaml      仅依赖 flutter SDK 与 rose_ext
├── manifest.json     扩展元信息、权限白名单、贡献声明与声明式设置
└── lib/
    └── main.dart     必须导出顶层入口函数 RosePlugin createPlugin()
```

> 扩展 `id` 必须符合反向域名风格（`^[a-z0-9]+([._-][a-z0-9]+)+$`），且不能以保留前缀 `iirose.` 开头。

## 3. 编写入口代码（`lib/main.dart`）

扩展的入口库必须导出顶层函数 `RosePlugin createPlugin()`，并在 `activate(RoseContext ctx)` 中注册所需能力：

```dart
import 'package:rose_ext/rose_ext.dart';

class HelloWorldPlugin implements RosePlugin {
  @override
  PluginManifest get manifest => const PluginManifest(
        id: 'example.hello_world',
        name: '问候助手',
        version: '0.1.0',
        api: '^1.0.0',
      );

  @override
  void activate(RoseContext ctx) {
    ctx.slots.add(
      Slots.paletteCommands,
      RoseCommand(
        id: 'hello',
        title: '发送问候提示',
        icon: RoseIcons.wavingHand,
        run: (RoseCommandContext c) {
          ctx.host.ui.toast('你好，来自 KoiROSE 扩展！');
        },
      ),
    );
  }
}

RosePlugin createPlugin() => HelloWorldPlugin();
```

> **提示**：运行时客户端始终以压缩包内的 `manifest.json` 作为权威清单与权限依据；代码里的 `manifest` 属性仅作开发期静态标识。若扩展需要调用 `ctx.slots.wrap` / `replace` 或使用 `Slots.overlay`，请在 `manifest.json` 中同时声明 `"ui.decorate"` 权限及对应 `contributes.slots` 项；若需读取 `ctx.host.privacy`，请将 `"api"` 设为 `"^1.1.0"`；若需使用 SDK 1.2 的钩子（`ctx.hook` / `ctx.tune`）、打包资源（`ctx.assets`）或平台门面，请将 `"api"` 设为 `"^1.2.0"` 并在 `contributes.hooks` 中声明钩子；若需使用 SDK 1.3 的 `ctx.host.prefs` 读写宿主白名单偏好，请将 `"api"` 设为 `"^1.3.0"` 并声明 `prefs.read` / `prefs.write` 权限与 `contributes.prefs` 键白名单。

## 4. 编译并打包 `.rosex`

```bash
dart run tool/rosex.dart build extensions/hello_world -o hello_world.rosex
```

该命令会自动完成以下检查与打包流程：
1. 校验 `manifest.json` 合法性（`id`、`version`、`api`、权限键与声明式设置规格）。
2. 使用内置绑定表将 `lib/` 下的 Dart 源码编译为跨平台字节码 `plugin.evc`（运行时会进一步校验沙箱限制，禁止 `dart:io`、`dart:isolate` 等未开放接口）。
3. 打包生成 `.rosex` 文件，并在终端打印文件大小与 SHA-256 校验值。

如不指定 `-o`，默认输出到 `<扩展目录>/build/<id>-<version>.rosex`。

## 5. 安装与本地调试

### 侧载安装（全平台正式版）
1. 打开 KoiROSE 客户端，进入左侧栏 **扩展 → 已安装**。
2. 点击右下角 **从文件安装** 浮窗按钮，选择刚生成的 `.rosex` 文件。
3. 在授权弹窗中核对权限与域名白名单，确认后即刻启用。

### 独立仓库开发
如果你的扩展准备像 [KoiROSE-Media-Station](https://github.com/KoiROSE-Open-Source/KoiROSE-Media-Station) 一样单独建仓，可在 `pubspec.yaml` 中直接通过 Git 依赖 `rose_ext`：

```yaml
dependencies:
  flutter:
    sdk: flutter
  rose_ext:
    git:
      url: https://github.com/KoiROSE-Open-Source/KoiROSE.git
      path: packages/rose_ext
      ref: main
```

打包时只需在本仓库根目录执行 `dart run tool/rosex.dart build /path/to/your_extension` 即可。

## 下一步

- 阅读 [清单、权限与声明式设置](manifest-and-settings.md) 了解如何声明权限、钩子与零代码配置页面。
- 阅读 [SDK 1.2 钩子与平台层](hooks-and-platform.md) 学习用 `ctx.hook` / `ctx.tune` 扩展外观、菜单、通知、托盘与平台参数。
- 阅读 [SDK API 与 UI 组件参考](api-reference.md) 查看全部管线、插槽与宿主能力。
- 浏览 [`examples/extensions/user_notes/`](../examples/extensions/user_notes/)、[`icon_theme/`](../examples/extensions/icon_theme/)、[`device_fixes/`](../examples/extensions/device_fixes/) 与 [`keyword_highlight/`](../examples/extensions/keyword_highlight/) 查看完整示例。
