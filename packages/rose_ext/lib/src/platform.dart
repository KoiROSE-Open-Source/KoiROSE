import 'dart:async';
import 'dart:typed_data';

import 'disposable.dart';
import 'models.dart';

/// 扩展包 `assets/` 目录里的一个文件。
abstract interface class RoseAsset {
  /// 相对 `assets/` 的路径。
  String get path;

  /// 字体注册到宿主时的字体族名；不是字体时为空串。
  String get family;

  Future<Uint8List> read();
}

/// 扩展包里的资源。路径相对 `assets/`，安装时已校验格式与大小。
abstract interface class RoseAssets {
  /// PNG 或 WebP，单张不超过 1024×1024、512 KB。
  RoseAsset image(String path);

  /// TTF 或 OTF，单个不超过 4 MB。以 `ext.<扩展 id>.<文件名>` 为族名注册。
  RoseAsset font(String path);

  /// WAV、M4A、OGG 或 CAF，不超过 1 MB。
  RoseAsset sound(String path);

  /// 其他文件，例如 iOS 触感的 AHAP 描述。
  RoseAsset data(String path);
}

/// 发往系统“正在播放”的信息。
final class NowPlayingInfo {
  const NowPlayingInfo({
    required this.title,
    this.artist = '',
    this.album = '',
    this.coverUrl,
    this.duration,
    this.position = Duration.zero,
    this.isPlaying = true,
    this.canSkip = false,
  });

  final String title;
  final String artist;
  final String album;
  final Uri? coverUrl;

  /// 未知时为 `null`（直播或尚未取得时长）。
  final Duration? duration;
  final Duration position;
  final bool isPlaying;
  final bool canSkip;

  NowPlayingInfo copyWith({
    String? title,
    String? artist,
    String? album,
    Uri? coverUrl,
    Duration? duration,
    Duration? position,
    bool? isPlaying,
    bool? canSkip,
  }) =>
      NowPlayingInfo(
        title: title ?? this.title,
        artist: artist ?? this.artist,
        album: album ?? this.album,
        coverUrl: coverUrl ?? this.coverUrl,
        duration: duration ?? this.duration,
        position: position ?? this.position,
        isPlaying: isPlaying ?? this.isPlaying,
        canSkip: canSkip ?? this.canSkip,
      );
}

/// 请求用户注意的原因。
enum AttentionReason { mention, privateMessage, other }

final class AttentionRequest {
  const AttentionRequest(this.reason, {this.critical = false});

  final AttentionReason reason;

  /// 持续提醒直到用户回到应用（macOS 程序坞持续弹跳）。
  final bool critical;
}

enum HapticKind { light, medium, heavy, selection, success, warning }

/// 自定义触感节奏里的一段。
final class HapticPulse {
  const HapticPulse(this.duration, {this.intensity = 1, this.pause = Duration.zero});

  final Duration duration;

  /// 0 到 1。
  final double intensity;

  /// 这一段之后的停顿。
  final Duration pause;
}

enum HapticStyle { semantic, pattern, ahap }

/// 一次触感反馈。只在安卓与 iOS 提供。
final class Haptic {
  const Haptic.semantic(HapticKind this.kind)
      : style = HapticStyle.semantic,
        pulses = const [],
        ahap = null;

  const Haptic.pattern(this.pulses)
      : style = HapticStyle.pattern,
        kind = null,
        ahap = null;

  /// iOS Core Haptics 描述文件；安卓上退化为中等强度的语义反馈。
  const Haptic.ahap(RoseAsset this.ahap)
      : style = HapticStyle.ahap,
        kind = null,
        pulses = const [];

  final HapticStyle style;
  final HapticKind? kind;
  final List<HapticPulse> pulses;
  final RoseAsset? ahap;
}

/// 保存文件的请求。
final class SaveFileRequest {
  const SaveFileRequest({required this.name, required this.bytes, this.mimeType});

  final String name;
  final Uint8List bytes;
  final String? mimeType;
}

/// 选取文件的请求。
final class PickFileRequest {
  const PickFileRequest({this.extensions = const [], this.imagesOnly = false});

  /// 不带点的扩展名，空表示不限。
  final List<String> extensions;
  final bool imagesOnly;
}

/// 用户选取的文件。
final class PickedFile {
  const PickedFile({required this.name, required this.bytes, this.mimeType});

  final String name;
  final Uint8List bytes;
  final String? mimeType;
}

/// 用户的公开资料（宿主 whois 缓存里的公开字段）。
final class RoseUserProfile {
  const RoseUserProfile({
    required this.user,
    this.mood = '',
    this.gender = '',
    this.title = '',
    this.roomId = '',
  });

  final RoseUser user;

  /// 个性签名。
  final String mood;
  final String gender;

  /// 自定义头衔。
  final String title;

  /// 所在房间；不可见时为空串。
  final String roomId;
}

/// 设备信息（无需权限，不含任何唯一标识）。
abstract interface class DeviceHost {
  /// `android`、`ios`、`macos`、`windows` 或 `linux`。
  String get platform;
  String get osVersion;

  /// 只在安卓有值。
  int? get androidSdk;

  /// 例如 `HUAWEI`；桌面端为空串。
  String get manufacturer;

  /// 例如 `HONOR`；桌面端为空串。
  String get brand;
  String get model;

  /// 例如 `HarmonyOS`、`EMUI`、`MIUI`、`HyperOS`、`ColorOS`；识别不出时为 `null`。
  String? get romName;
  String? get romVersion;
  String get appVersion;
}

/// 主动的系统操作。
abstract interface class SystemHost {
  /// 触感反馈（无需权限，经过 `service.haptic`）。
  Future<void> haptic(Haptic haptic);

  /// 调用系统分享（需要 `system.integrate`）。至少提供一项。
  Future<void> share({String? text, Uri? url, RoseAsset? file});

  /// 保持屏幕常亮，撤销即恢复；扩展停用时自动撤销（需要 `system.integrate`）。
  Disposable keepAwake();

  /// 是否随系统登录启动（只在桌面端提供）。
  Future<bool> get launchAtLogin;

  /// 每次调用都先由用户确认（需要 `system.integrate`）。返回用户是否同意。
  Future<bool> setLaunchAtLogin(bool enabled);
}
