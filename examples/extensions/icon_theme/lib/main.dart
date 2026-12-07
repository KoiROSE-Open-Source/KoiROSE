import 'package:flutter/widgets.dart';
import 'package:rose_ext/rose_ext.dart';

/// 扩展包入口：宿主加载字节码后调用这个顶层函数。
RosePlugin createPlugin() => IconThemePlugin();

/// 示例扩展：花瓣图标。
///
/// - `look.icon`：一部分图标换成包里 `assets/fonts/petal-glyphs.ttf` 的字形，
///   一部分换成宿主图标字体 `MaterialIcons` 里的其他字形，其余交给宿主。
/// - `look.theme`：把默认主题色换成玫瑰红。用户在“设置 · 外观”里手动选过的
///   主题色始终优先。
///
/// 两个钩子的结果都由宿主缓存，图标按 id、主题按明暗，平时不会进入字节码。
class IconThemePlugin implements RosePlugin {
  @override
  PluginManifest get manifest => const PluginManifest(
        id: 'example.icon_theme',
        name: '花瓣图标',
        version: '1.0.0',
        api: '^1.2.0',
      );

  /// 扩展字体里的字形，键是 `RoseIconId.name`。
  static const Map<String, int> petalGlyphs = {
    'send': 0xE001,
    'mention': 0xE002,
    'favorited': 0xE003,
    'star': 0xE004,
  };

  /// 宿主图标字体里的其他字形。正式版保留全部 Material 字形，任意码点都能用。
  static const Map<String, IconData> materialGlyphs = {
    'garden': IconData(0xf17b, fontFamily: 'MaterialIcons'), // local_florist_outlined
    'gardenSelected': IconData(0xe393, fontFamily: 'MaterialIcons'), // local_florist
    'favorite': IconData(0xe25c, fontFamily: 'MaterialIcons'), // favorite_border
  };

  /// 默认主题色。
  static const int seedArgb = 0xFFD9467A;

  @override
  void activate(RoseContext ctx) {
    // 字体在第一次取用时注册，族名是 ext.example.icon_theme.petal-glyphs。
    final family = ctx.assets.font('fonts/petal-glyphs.ttf').family;

    ctx.hook(Hooks.icon, (id, next) {
      final petal = petalGlyphs[id.name];
      if (petal != null) {
        // 字体族名运行时才知道，所以这里不是常量。宿主打包时保留全部字形，
        // 运行时构造的 IconData 能正常显示。
        // ignore: non_const_argument_for_const_parameter
        return RoseVisual.glyph(IconData(petal, fontFamily: family));
      }
      final material = materialGlyphs[id.name];
      if (material != null) return RoseVisual.glyph(material);
      return next(id);
    });

    ctx.hook(Hooks.theme, (brightness, next) {
      return next(brightness).copyWith(seed: const Color(seedArgb));
    });
  }
}
