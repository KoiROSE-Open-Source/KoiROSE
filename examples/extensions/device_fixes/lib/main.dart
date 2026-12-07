import 'package:rose_ext/rose_ext.dart';

/// 扩展包入口：宿主加载字节码后调用这个顶层函数。
RosePlugin createPlugin() => DeviceFixesPlugin();

/// 示例扩展：机型修正。
///
/// “哪台设备该怎么做”的判断全部放在扩展里，宿主与原生层只提供参数。这里只有
/// 一条规则：华为与荣耀（含鸿蒙、EMUI、MagicOS）设备的媒体通知。规则里的取值
/// 是示意，真正发布前应当先在受影响的设备上复现问题，再确认是哪个参数修好的。
///
/// 清单里四个 `tune.android.*` 写作可选（带 `?`），所以这个扩展在任何平台都能
/// 安装；非安卓设备上 `activate` 直接返回，不参与任何钩子。
class DeviceFixesPlugin implements RosePlugin {
  @override
  PluginManifest get manifest => const PluginManifest(
        id: 'example.device_fixes',
        name: '机型修正',
        version: '1.0.0',
        api: '^1.2.0',
      );

  /// 通知栏标题的最大长度，超出部分以省略号结尾。
  static const int maxTitleLength = 40;

  @override
  void activate(RoseContext ctx) {
    final device = ctx.host.device;
    if (device.platform != 'android') {
      ctx.log('当前平台是 ${device.platform}，无需修正');
      return;
    }
    if (!_isHuaweiFamily(device)) {
      ctx.log('${device.manufacturer} ${device.model} 没有匹配的规则');
      return;
    }

    ctx.log('匹配规则：华为与荣耀媒体通知（${device.romName ?? '未知系统'}）');
    // 封面同时以位图与地址写入，补写显示字段，时长未知时按直播处理。
    ctx.tune(Tunables.androidNowPlayingArtwork, 'both');
    ctx.tune(Tunables.androidNowPlayingDisplayFields, true);
    ctx.tune(Tunables.androidNowPlayingUnknownDuration, 'live');
    // 让消息通知以横幅弹出。
    ctx.tune(Tunables.androidNotificationImportance, 'high');

    // 过长的标题在这类通知栏里会挤掉歌手名，先截短再交给宿主。
    // 输入为 null 表示清除“正在播放”，原样交给宿主。
    ctx.hook(Hooks.nowPlaying, (info, next) async {
      await next(info?.copyWith(title: clip(info.title, maxTitleLength)));
    });
  }

  static bool _isHuaweiFamily(DeviceHost device) {
    final manufacturer = device.manufacturer.toUpperCase();
    final brand = device.brand.toUpperCase();
    final rom = device.romName;
    return manufacturer == 'HUAWEI' ||
        brand == 'HUAWEI' ||
        brand == 'HONOR' ||
        rom == 'HarmonyOS' ||
        rom == 'EMUI' ||
        rom == 'MagicOS';
  }

  /// 把 [text] 截到最多 [max] 个字符。
  static String clip(String text, int max) =>
      text.length <= max ? text : '${text.substring(0, max - 1)}…';
}
