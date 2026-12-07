# 花瓣图标（示例扩展）

`example.icon_theme` 把发送、提及、喜欢、收藏和花园几个图标换成花瓣风格，并把默认主题色换成玫瑰红。它示范 SDK 1.2 的显示钩子 `look.icon`、`look.theme` 与扩展资源 `ctx.assets`。

## 用到的钩子

| 钩子 | 作用 | 权限 |
| --- | --- | --- |
| `look.icon` | 按 `RoseIconId.name` 换图标，其余交给宿主 | `ui.decorate` |
| `look.theme` | 默认主题色改为 `0xFFD9467A`；用户在“设置 · 外观”里手动选过的主题色始终优先 | `ui.decorate` |

两个钩子都是 `pure` 模式，宿主按键缓存（图标按 id，主题按明暗与宿主种子色），界面平时只查缓存，不进入字节码。

## 图标从哪里来

**扩展自带的字体。** `assets/fonts/petal-glyphs.ttf` 是一个只有四个字形的小字体，码点在私用区：

| 码点 | 字形 | 替换的图标 |
| --- | --- | --- |
| `U+E001` | 纸飞机 | `send` |
| `U+E002` | 圆环 | `mention` |
| `U+E003` | 花瓣 | `favorited` |
| `U+E004` | 五角星 | `star` |

字体由 `tool/make_font.py` 用几何多边形生成，没有取自任何现有字体，以 CC0 发布。重新生成需要 `fonttools`：

```bash
python tool/make_font.py assets/fonts/petal-glyphs.ttf
```

宿主在第一次 `ctx.assets.font(...)` 时注册字体，族名为 `ext.<扩展 id>.<不含扩展名的文件名>`，这里是 `ext.example.icon_theme.petal-glyphs`，由 `RoseAsset.family` 给出：

```dart
final family = ctx.assets.font('fonts/petal-glyphs.ttf').family;
RoseVisual.glyph(IconData(0xE001, fontFamily: family));
```

**宿主的图标字体。** 正式版打包时保留全部 Material 字形（`--no-tree-shake-icons`），所以 `IconData(码点, fontFamily: 'MaterialIcons')` 的任意码点都能显示。示例用这种方式把 `garden`、`gardenSelected`、`favorite` 换成了花朵与空心爱心。不想带字体时，只用这一种方式也可以。

## 换成自己的字体

1. 把 TTF 或 OTF 放进 `assets/fonts/`，单个不超过 4 MB，并确认字体许可允许随扩展分发。
2. 在 `petalGlyphs` 里填上 `RoseIconId` 的名字与码点。全部可用的名字见 `RoseIconId.values`，或在运行时读 `ctx.host.hooks.specOf('look.icon')!.keys`。
3. 想给正文换字体，再放一个正文字体，交给主题：

```dart
final text = ctx.assets.font('fonts/your-sans.ttf');
ctx.hook(Hooks.theme, (brightness, next) =>
    next(brightness).copyWith(seed: const Color(0xFFD9467A), font: text));
```

用户在外观设置里手动选过字体时，扩展的字体不生效。本示例没有附带正文字体：可以随仓库分发、又小到适合放进示例的中文字体并不存在，所以只给出写法。

## 编译与安装

```bash
dart run tool/rosex.dart build examples/extensions/icon_theme
```

`rosex build` 会把 `assets/` 整个打进包里；安装时宿主逐个校验格式与大小（见 [`04-package-and-sources.md`](../../../docs/extensions/04-package-and-sources.md)）。测试：`test/ext/runtime/examples_1_2_test.dart`。
