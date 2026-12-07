import 'dart:async';

import 'package:flutter/widgets.dart';

import 'looks.dart';
import 'models.dart';
import 'permissions.dart';
import 'platform.dart';
import 'slot_types.dart';

/// 一个钩子：宿主在某处把输入 [I] 算成输出 [O]，扩展以中间件的方式参与。
///
/// 钩子以 [name] 区分；同名即同一个钩子。宿主可提供的全部钩子见 [Hooks] 与
/// [Tunables]，当前宿主与平台实际提供哪些，见 `RoseHost.hooks`。
final class Hook<I, O> {
  const Hook(this.name);

  final String name;

  @override
  bool operator ==(Object other) => other is Hook && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'Hook($name)';
}

/// 中间件：拿到输入与“交给下一层”的函数，返回输出。
///
/// - 改输入：`return next(changed);`
/// - 改输出：`return transform(next(input));`
/// - 接管：不调用 `next`，直接返回自己的结果；
/// - 旁观：`return next(input);`，顺便记下点什么。
///
/// 多个扩展挂在同一个钩子上时，`order` 大的在外层；宿主自己的实现永远在最里层。
typedef Middleware<I, O> = O Function(I input, O Function(I input) next);

/// 钩子的调用方式，决定宿主何时调用、如何缓存、出错时怎样回退。
enum HookMode {
  /// 数据流经时每次调用，可同步或异步。
  flow,

  /// 需要时调用；必须同步、无副作用、廉价。结果按键缓存，`invalidate` 或扩展启停时失效。
  pure,

  /// 构建界面时调用，输入是区域参数，输出是控件。
  ui,

  /// 需要列表时调用（打开菜单、渲染标签栏）。
  list,

  /// 宿主读取原生参数时调用，输入为空，`next` 返回宿主默认值。
  tunable,
}

/// 宿主对一个钩子的描述。扩展作者看不到实现，只看描述。
final class HookSpec {
  const HookSpec({
    required this.name,
    required this.summary,
    required this.mode,
    required this.since,
    this.permission,
    this.timeout,
    this.platforms = const {},
    this.choices,
    this.keys,
  });

  final String name;

  /// 一句话说明，授权框与开发者工具直接使用。
  final String summary;

  final HookMode mode;

  /// 开始提供的接口版本。
  final String since;

  /// 参与这个钩子需要的权限；为空表示无需权限。
  final RosePermission? permission;

  /// 异步钩子单层超时。
  final Duration? timeout;

  /// 在哪些平台提供；空集表示全平台。取值同 `DeviceHost.platform`。
  final Set<String> platforms;

  /// 参数钩子的全部可选值，第一个是宿主默认值。
  final List<Object>? choices;

  /// 键空间有限的钩子（例如 `look.icon`）的全部键。
  final List<String>? keys;
}

/// 当前宿主在当前平台提供的全部钩子。
abstract interface class HookCatalog {
  /// 当前平台是否提供 [hook]。
  bool supports(Hook<Object?, Object?> hook);

  HookSpec? specOf(String name);

  Iterable<HookSpec> get all;
}

/// 全部应用内与平台钩子。参数钩子见 [Tunables]。
abstract final class Hooks {
  // ── 显示：一个东西在本机长什么样 ───────────────────────────────────────────

  /// 用户在本机的显示（名字与徽标），按 uid 缓存。
  static const userLook = Hook<RoseUser, UserLook>('look.user');

  /// 房间在本机的显示，按房间 id 缓存。
  static const roomLook = Hook<RoseRoom, RoomLook>('look.room');

  /// 界面图标，按图标 id 缓存。
  static const icon = Hook<RoseIconId, RoseVisual>('look.icon');

  /// 主题的种子色与字体，按明暗缓存。
  static const theme = Hook<Brightness, ThemeLook>('look.theme');

  /// 应用在前台时播放的提示音，按事件缓存。
  static const sound = Hook<SoundEvent, RoseSound>('look.sound');

  /// 移动端系统栏的颜色与图标明暗。
  static const systemBars = Hook<Brightness, SystemBarsLook>('look.systemBars');

  /// 桌面端窗口的标题、材质与置顶。
  static const window = Hook<void, WindowLook>('look.window');

  /// 系统通知的图标、强调色、提示音与分组。
  static const notificationLook =
      Hook<RoseNotification, NotificationLook>('look.notification');

  /// 应用角标。
  static const appBadge = Hook<UnreadSummary, AppBadge>('look.appBadge');

  /// 桌面端程序坞与任务栏里的应用图标；`null` 表示使用应用自带图标。
  static const appIcon = Hook<void, RoseVisual?>('look.appIcon');

  /// 桌面端托盘与菜单栏图标。
  static const tray = Hook<void, TrayLook>('look.tray');

  // ── 菜单与集合 ────────────────────────────────────────────────────────────

  static const userMenu = Hook<UserMenuContext, List<MenuEntry>>('menu.user');
  static const messageMenu = Hook<RoseMessageRef, List<MenuEntry>>('menu.message');
  static const roomMenu = Hook<RoseRoom, List<MenuEntry>>('menu.room');
  static const mediaMenu = Hook<RoseMedia, List<MenuEntry>>('menu.media');

  /// 资料页“资料”标签里的卡片。
  static const profileSections =
      Hook<RoseUser, List<ProfileSection>>('list.profileSections');

  /// 资料页末尾的标签页，宿主最多显示 3 个。
  static const profileTabs = Hook<RoseUser, List<ProfileTab>>('list.profileTabs');

  /// 桌面端托盘与菜单栏的菜单。
  static const trayMenu = Hook<void, List<MenuEntry>>('list.trayMenu');

  /// 系统快捷方式：安卓长按图标、iOS 主屏幕快捷操作、macOS 程序坞菜单。
  static const appShortcuts = Hook<void, List<AppShortcut>>('list.appShortcuts');

  // ── 界面区域 ──────────────────────────────────────────────────────────────

  /// 具名界面区域。`next(args)` 是宿主原本的控件。
  static Hook<SlotArgs, Widget> ui(String area) => Hook('ui.$area');

  // ── 系统服务 ──────────────────────────────────────────────────────────────

  /// 发往系统“正在播放”的信息；输入为 `null` 表示清除。
  static const nowPlaying = Hook<NowPlayingInfo?, Future<void>>('service.nowPlaying');

  /// 系统通知的展示。
  static const showNotification =
      Hook<RoseNotification, Future<void>>('service.notification');

  /// 打开外部链接。
  static const openLink = Hook<Uri, Future<void>>('service.openLink');

  /// 处理 `koirose://` 链接；返回 `true` 表示已处理。
  static const deepLink = Hook<Uri, Future<bool>>('service.deepLink');

  /// 媒体与图片地址改写，按地址缓存。
  static const mediaUrl = Hook<Uri, Uri>('service.mediaUrl');

  /// 请求用户注意：任务栏闪烁、程序坞弹跳。
  static const attention = Hook<AttentionRequest, Future<void>>('service.attention');

  /// 触感反馈。宿主自己的每次触感都经过这里。
  static const haptic = Hook<Haptic, Future<void>>('service.haptic');

  /// 保存文件；返回是否已保存。
  static const saveFile = Hook<SaveFileRequest, Future<bool>>('service.saveFile');

  /// 选取文件；用户取消时返回 `null`。
  static const pickFile = Hook<PickFileRequest, Future<PickedFile?>>('service.pickFile');
}

/// 各平台原生层的可调参数。可选值见 `HookSpec.choices`，第一个是默认值。
abstract final class Tunables {
  static const androidNowPlayingArtwork =
      Hook<void, String>('tune.android.nowPlaying.artwork');
  static const androidNowPlayingDisplayFields =
      Hook<void, bool>('tune.android.nowPlaying.displayFields');
  static const androidNowPlayingUnknownDuration =
      Hook<void, String>('tune.android.nowPlaying.unknownDuration');
  static const androidNowPlayingPositionSync =
      Hook<void, String>('tune.android.nowPlaying.positionSync');
  static const androidNowPlayingStyle =
      Hook<void, String>('tune.android.nowPlaying.style');
  static const androidNowPlayingLargeIcon =
      Hook<void, bool>('tune.android.nowPlaying.largeIcon');
  static const androidNotificationImportance =
      Hook<void, String>('tune.android.notification.importance');
  static const androidAudioFocus = Hook<void, String>('tune.android.audio.focus');
  static const iosAudioMixWithOthers =
      Hook<void, bool>('tune.ios.audio.mixWithOthers');
  static const iosAudioCategory = Hook<void, String>('tune.ios.audio.category');
  static const macosDockShowWhenHidden =
      Hook<void, bool>('tune.macos.dock.showWhenHidden');
  static const windowsCloseToTray =
      Hook<void, bool>('tune.windows.tray.closeToTray');

  static const List<Hook<void, Object>> all = [
    androidNowPlayingArtwork,
    androidNowPlayingDisplayFields,
    androidNowPlayingUnknownDuration,
    androidNowPlayingPositionSync,
    androidNowPlayingStyle,
    androidNowPlayingLargeIcon,
    androidNotificationImportance,
    androidAudioFocus,
    iosAudioMixWithOthers,
    iosAudioCategory,
    macosDockShowWhenHidden,
    windowsCloseToTray,
  ];
}

/// 用户菜单出现的位置。
enum UserSurface { chat, memberList, directList, profile }

/// 用户菜单的输入。
final class UserMenuContext {
  const UserMenuContext({
    required this.user,
    required this.surface,
    this.roomId,
    this.isSelf = false,
  });

  final RoseUser user;
  final UserSurface surface;
  final String? roomId;
  final bool isSelf;
}

/// 菜单里的一项，用于用户、消息、房间、媒体菜单与托盘菜单。
final class MenuEntry {
  const MenuEntry({
    required this.id,
    required this.label,
    required this.run,
    this.visual,
    this.destructive = false,
    this.pinned = false,
    this.enabled = true,
    this.checked,
  });

  /// 宿主项形如 `host.block`；扩展项由宿主自动加上扩展 id 前缀。
  final String id;
  final String label;
  final RoseVisual? visual;

  /// 在系统菜单（托盘、菜单栏）里触发时 `context` 为 `null`。
  final FutureOr<void> Function(BuildContext? context) run;
  final bool destructive;

  /// 宿主的安全类项（屏蔽、举报）为 `true`，不能被移除。
  final bool pinned;

  /// 为 `false` 时置灰、不可点，托盘里用来显示一行状态。
  final bool enabled;

  /// 开关类的项：`true` 打勾，`false` 不打勾，`null` 不是开关。目前只有托盘
  /// 与菜单栏菜单显示勾。
  final bool? checked;
}

/// 资料页“资料”标签里的一张卡片。
final class ProfileSection {
  const ProfileSection({required this.id, required this.title, required this.build});

  final String id;
  final String title;
  final Widget Function(BuildContext context) build;
}

/// 资料页末尾的一个标签页。
final class ProfileTab {
  const ProfileTab({
    required this.id,
    required this.label,
    required this.build,
    this.visual,
  });

  final String id;
  final String label;
  final RoseVisual? visual;
  final Widget Function(BuildContext context) build;
}

/// 一个系统快捷方式。
final class AppShortcut {
  const AppShortcut({
    required this.id,
    required this.label,
    required this.run,
    this.visual,
  });

  final String id;
  final String label;
  final RoseVisual? visual;
  final FutureOr<void> Function() run;
}
