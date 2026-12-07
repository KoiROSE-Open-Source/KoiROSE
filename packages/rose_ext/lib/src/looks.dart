import 'dart:ui' show Brightness, Color;

import 'package:flutter/widgets.dart' show IconData;

import 'platform.dart';

/// 能显示的东西：一个字形，或一张扩展包里的图片。
final class RoseVisual {
  /// [RoseIcons] 里的字形，或扩展字体里的字形（`fontFamily` 取 `RoseAsset.family`）。
  const RoseVisual.glyph(IconData this.glyph) : image = null;

  /// 扩展包里的图片。
  const RoseVisual.image(RoseAsset this.image) : glyph = null;

  final IconData? glyph;
  final RoseAsset? image;
}

/// 能播放的声音。
final class RoseSound {
  const RoseSound.system()
      : kind = RoseSoundKind.system,
        asset = null;
  const RoseSound.silent()
      : kind = RoseSoundKind.silent,
        asset = null;
  const RoseSound.asset(RoseAsset this.asset) : kind = RoseSoundKind.asset;

  final RoseSoundKind kind;
  final RoseAsset? asset;
}

enum RoseSoundKind { system, silent, asset }

/// 名字旁的小徽标。
final class RoseBadge {
  const RoseBadge(this.text, {this.visual, this.tooltip});

  /// 最多 6 个字符，超出部分由宿主截断。
  final String text;
  final RoseVisual? visual;
  final String? tooltip;
}

/// 用户在本机的显示。
final class UserLook {
  const UserLook({required this.name, this.isAlias = false, this.badges = const []});

  /// 宿主默认是原昵称。
  final String name;

  /// 改过名字的中间件应置为 `true`，宿主据此在名字旁显示备注标记并提供原名。
  final bool isAlias;

  /// 宿主最多显示 2 个。
  final List<RoseBadge> badges;

  UserLook copyWith({String? name, bool? isAlias, List<RoseBadge>? badges}) => UserLook(
        name: name ?? this.name,
        isAlias: isAlias ?? this.isAlias,
        badges: badges ?? this.badges,
      );
}

/// 房间在本机的显示。
final class RoomLook {
  const RoomLook({required this.name, this.badges = const []});

  final String name;
  final List<RoseBadge> badges;

  RoomLook copyWith({String? name, List<RoseBadge>? badges}) =>
      RoomLook(name: name ?? this.name, badges: badges ?? this.badges);
}

/// 主题：种子色决定整套配色，字体决定全局文字。
///
/// 扩展的结果只作为默认值，用户在“设置 · 外观”里手动选过的主题色或字体始终优先。
final class ThemeLook {
  const ThemeLook({required this.seed, this.font});

  final Color seed;

  /// 扩展包里的字体；为 `null` 时使用宿主字体。
  final RoseAsset? font;

  ThemeLook copyWith({Color? seed, RoseAsset? font}) =>
      ThemeLook(seed: seed ?? this.seed, font: font ?? this.font);
}

/// 应用在前台时会播放提示音的事件。
enum SoundEvent { mention, privateMessage, publicMessage, userJoined, mediaChanged }

/// 移动端系统栏。颜色只在安卓生效，图标明暗在安卓与 iOS 生效。
final class SystemBarsLook {
  const SystemBarsLook({this.statusBar, this.navigationBar, this.iconBrightness});

  final Color? statusBar;
  final Color? navigationBar;
  final Brightness? iconBrightness;

  SystemBarsLook copyWith({
    Color? statusBar,
    Color? navigationBar,
    Brightness? iconBrightness,
  }) =>
      SystemBarsLook(
        statusBar: statusBar ?? this.statusBar,
        navigationBar: navigationBar ?? this.navigationBar,
        iconBrightness: iconBrightness ?? this.iconBrightness,
      );
}

/// 窗口背景材质。`mica` 与 `acrylic` 只在 Windows 11，`vibrancy` 只在 macOS。
enum WindowMaterial { none, mica, acrylic, vibrancy }

/// 桌面端窗口。
final class WindowLook {
  const WindowLook({
    required this.title,
    this.material = WindowMaterial.none,
    this.alwaysOnTop = false,
  });

  final String title;
  final WindowMaterial material;
  final bool alwaysOnTop;

  WindowLook copyWith({String? title, WindowMaterial? material, bool? alwaysOnTop}) =>
      WindowLook(
        title: title ?? this.title,
        material: material ?? this.material,
        alwaysOnTop: alwaysOnTop ?? this.alwaysOnTop,
      );
}

/// 系统通知的外观。各字段在不支持的平台上被忽略。
final class NotificationLook {
  const NotificationLook({
    this.smallIcon,
    this.largeIcon,
    this.accent,
    this.sound = const RoseSound.system(),
    this.group,
  });

  /// 安卓状态栏小图标（只取透明度）。
  final RoseAsset? smallIcon;

  /// 安卓大图标与 Windows 通知头像。
  final RoseAsset? largeIcon;

  /// 安卓强调色。
  final Color? accent;

  /// 安卓、iOS、macOS 全部生效；Windows 只区分系统声音与静音。
  final RoseSound sound;

  /// 安卓通知分组键。
  final String? group;

  NotificationLook copyWith({
    RoseAsset? smallIcon,
    RoseAsset? largeIcon,
    Color? accent,
    RoseSound? sound,
    String? group,
  }) =>
      NotificationLook(
        smallIcon: smallIcon ?? this.smallIcon,
        largeIcon: largeIcon ?? this.largeIcon,
        accent: accent ?? this.accent,
        sound: sound ?? this.sound,
        group: group ?? this.group,
      );
}

/// 未读摘要，是角标钩子的输入。
final class UnreadSummary {
  const UnreadSummary({
    this.private = 0,
    this.mentions = 0,
    this.public = 0,
    this.notifications = 0,
  });

  final int private;
  final int mentions;
  final int public;
  final int notifications;
}

enum AppBadgeKind { none, dot, count }

/// 应用角标。
final class AppBadge {
  const AppBadge.none()
      : kind = AppBadgeKind.none,
        count = 0;
  const AppBadge.dot()
      : kind = AppBadgeKind.dot,
        count = 0;
  const AppBadge.count(this.count) : kind = AppBadgeKind.count;

  final AppBadgeKind kind;
  final int count;
}

/// 桌面端托盘与菜单栏图标。
final class TrayLook {
  const TrayLook({required this.tooltip, this.icon, this.visible = true});

  /// `null` 表示使用应用自带图标。
  final RoseVisual? icon;
  final String tooltip;
  final bool visible;

  TrayLook copyWith({RoseVisual? icon, String? tooltip, bool? visible}) => TrayLook(
        icon: icon ?? this.icon,
        tooltip: tooltip ?? this.tooltip,
        visible: visible ?? this.visible,
      );
}

/// 宿主界面图标的语义 id，是 `look.icon` 钩子的输入。
///
/// 以名字区分，宿主后续版本只增不改。当前宿主已迁移的全部 id 见
/// `host.hooks.specOf('look.icon')!.keys`。
final class RoseIconId {
  const RoseIconId._(this.name);

  final String name;

  @override
  bool operator ==(Object other) => other is RoseIconId && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'RoseIconId($name)';

  static RoseIconId? byName(String name) => _byName[name];

  static final Map<String, RoseIconId> _byName = {for (final id in values) id.name: id};

  // 外壳与导航。`xxxSelected` 是导航项选中时的样子。

  /// 房间。
  static const room = RoseIconId._('room');
  static const roomSelected = RoseIconId._('roomSelected');

  /// 私聊。
  static const privateChat = RoseIconId._('privateChat');
  static const privateChatSelected = RoseIconId._('privateChatSelected');

  /// 探索。
  static const explore = RoseIconId._('explore');
  static const exploreSelected = RoseIconId._('exploreSelected');

  /// 社区。
  static const community = RoseIconId._('community');
  static const communitySelected = RoseIconId._('communitySelected');

  /// 花园。
  static const garden = RoseIconId._('garden');
  static const gardenSelected = RoseIconId._('gardenSelected');

  /// 扩展。
  static const extensions = RoseIconId._('extensions');
  static const extensionsSelected = RoseIconId._('extensionsSelected');

  /// 设置。
  static const settings = RoseIconId._('settings');
  static const settingsSelected = RoseIconId._('settingsSelected');

  /// 搜索。
  static const search = RoseIconId._('search');

  /// 打开抽屉或侧栏。
  static const menu = RoseIconId._('menu');

  /// 更多操作（竖排三点）。
  static const more = RoseIconId._('more');

  /// 收起侧栏。
  static const collapseSidebar = RoseIconId._('collapseSidebar');

  /// 正在播放的指示。
  static const nowPlaying = RoseIconId._('nowPlaying');

  /// 网络断开。
  static const offline = RoseIconId._('offline');

  // 通用操作。

  /// 关闭、清空输入。
  static const close = RoseIconId._('close');

  /// 返回。
  static const back = RoseIconId._('back');

  /// 新建、添加。
  static const add = RoseIconId._('add');

  /// 刷新、重试。
  static const refresh = RoseIconId._('refresh');

  /// 删除。
  static const delete = RoseIconId._('delete');

  /// 全部清除。
  static const clearAll = RoseIconId._('clearAll');

  /// 复制。
  static const copy = RoseIconId._('copy');

  /// 编辑。
  static const edit = RoseIconId._('edit');

  /// 确认、已选中。
  static const confirm = RoseIconId._('confirm');

  /// 链接。
  static const link = RoseIconId._('link');

  /// 在外部打开。
  static const openExternal = RoseIconId._('openExternal');

  /// 下载、导出。
  static const download = RoseIconId._('download');

  /// 上传。
  static const upload = RoseIconId._('upload');

  /// 撤销、撤回。
  static const undo = RoseIconId._('undo');

  /// 历史记录。
  static const history = RoseIconId._('history');

  /// 展开。
  static const expand = RoseIconId._('expand');

  /// 进入下一级。
  static const disclosure = RoseIconId._('disclosure');

  /// 下拉选择。
  static const dropdown = RoseIconId._('dropdown');

  /// 退出登录、离开。
  static const logout = RoseIconId._('logout');

  // 状态与提示。

  /// 说明。
  static const info = RoseIconId._('info');

  /// 帮助。
  static const help = RoseIconId._('help');

  /// 警告。
  static const warning = RoseIconId._('warning');

  /// 出错、发送失败。
  static const error = RoseIconId._('error');

  /// 成功、已完成。
  static const success = RoseIconId._('success');

  /// 禁止、已屏蔽。
  static const block = RoseIconId._('block');

  /// 已锁定。
  static const locked = RoseIconId._('locked');

  /// 隐藏、不可见。
  static const hidden = RoseIconId._('hidden');

  /// 可见。
  static const visible = RoseIconId._('visible');

  /// 等待中、时间。
  static const pending = RoseIconId._('pending');

  /// 图片加载失败。
  static const brokenImage = RoseIconId._('brokenImage');

  // 聊天。

  /// 发送。
  static const send = RoseIconId._('send');

  /// 提及。
  static const mention = RoseIconId._('mention');

  /// 回复。
  static const reply = RoseIconId._('reply');

  /// 复读（+1）。
  static const plusOne = RoseIconId._('plusOne');

  /// 添加回应。
  static const reaction = RoseIconId._('reaction');

  /// 未读消息。
  static const unread = RoseIconId._('unread');

  /// 回到最新消息。
  static const jumpToLatest = RoseIconId._('jumpToLatest');

  /// 下方有新消息。
  static const newMessages = RoseIconId._('newMessages');

  /// 空会话。
  static const emptyChat = RoseIconId._('emptyChat');

  /// 资料卡。
  static const userCard = RoseIconId._('userCard');

  /// 管理权限。
  static const moderation = RoseIconId._('moderation');

  /// 公告、广播。
  static const announcement = RoseIconId._('announcement');

  /// 安全、隐私与屏蔽。
  static const safety = RoseIconId._('safety');

  /// 评论。
  static const comment = RoseIconId._('comment');

  // 输入框。

  /// 展开工具抽屉。
  static const attach = RoseIconId._('attach');

  /// 表情。
  static const emoji = RoseIconId._('emoji');

  /// 切回键盘。
  static const keyboard = RoseIconId._('keyboard');

  /// 图片。
  static const image = RoseIconId._('image');

  /// 语音。
  static const voice = RoseIconId._('voice');

  /// 涂鸦。
  static const doodle = RoseIconId._('doodle');

  /// 骰子。
  static const dice = RoseIconId._('dice');

  /// 弹幕。
  static const danmaku = RoseIconId._('danmaku');

  /// 匿名发送。
  static const anonymous = RoseIconId._('anonymous');

  /// 写长文、留言卡。
  static const compose = RoseIconId._('compose');

  /// 贴纸。
  static const sticker = RoseIconId._('sticker');

  /// 贴纸商店。
  static const stickerStore = RoseIconId._('stickerStore');

  /// 收藏（空心星）。
  static const starOutline = RoseIconId._('starOutline');

  /// 收藏（实心星）。
  static const star = RoseIconId._('star');

  // 侧栏。

  /// 联系人。
  static const contacts = RoseIconId._('contacts');

  /// 信箱。
  static const mailbox = RoseIconId._('mailbox');

  /// 通知。
  static const notification = RoseIconId._('notification');

  /// 热门。
  static const trending = RoseIconId._('trending');

  /// 找人。
  static const findPeople = RoseIconId._('findPeople');

  /// 收藏夹。
  static const bookmarks = RoseIconId._('bookmarks');

  /// 动态、相册。
  static const moments = RoseIconId._('moments');

  /// 论坛。
  static const forum = RoseIconId._('forum');

  /// 任务。
  static const tasks = RoseIconId._('tasks');

  /// 总览。
  static const overview = RoseIconId._('overview');

  /// 银行。
  static const bank = RoseIconId._('bank');

  /// 股市。
  static const stocks = RoseIconId._('stocks');

  /// 商店。
  static const shop = RoseIconId._('shop');

  /// 抽奖。
  static const lottery = RoseIconId._('lottery');

  /// 排行榜。
  static const leaderboard = RoseIconId._('leaderboard');

  // 资料。

  /// 用户。
  static const user = RoseIconId._('user');

  /// 加好友。
  static const addFriend = RoseIconId._('addFriend');

  /// 喜欢（未点）。
  static const favorite = RoseIconId._('favorite');

  /// 喜欢（已点）。
  static const favorited = RoseIconId._('favorited');

  /// 位置。
  static const location = RoseIconId._('location');

  /// 房产。
  static const house = RoseIconId._('house');

  // 媒体与播放条。

  /// 音乐。
  static const music = RoseIconId._('music');

  /// 视频。
  static const video = RoseIconId._('video');

  /// 播放。
  static const play = RoseIconId._('play');

  /// 暂停。
  static const pause = RoseIconId._('pause');

  /// 停止。
  static const stop = RoseIconId._('stop');

  /// 下一首、切歌。
  static const skipNext = RoseIconId._('skipNext');

  /// 播放列表。
  static const playlist = RoseIconId._('playlist');

  /// 曲库、点歌。
  static const musicLibrary = RoseIconId._('musicLibrary');

  /// 画中画。
  static const pictureInPicture = RoseIconId._('pictureInPicture');

  /// 投票。
  static const vote = RoseIconId._('vote');

  /// 静音。
  static const mute = RoseIconId._('mute');

  /// 音量。
  static const volume = RoseIconId._('volume');

  /// 歌词。
  static const lyrics = RoseIconId._('lyrics');

  /// 全屏。
  static const fullscreen = RoseIconId._('fullscreen');

  /// 摄像头已关闭。
  static const videoOff = RoseIconId._('videoOff');

  static const List<RoseIconId> values = [
    room, roomSelected, privateChat, privateChatSelected, explore, exploreSelected,
    community, communitySelected, garden, gardenSelected, extensions, extensionsSelected,
    settings, settingsSelected, search, menu, more, collapseSidebar, nowPlaying, offline,
    close, back, add, refresh, delete, clearAll, copy, edit, confirm, link, openExternal,
    download, upload, undo, history, expand, disclosure, dropdown, logout,
    info, help, warning, error, success, block, locked, hidden, visible, pending, brokenImage,
    send, mention, reply, plusOne, reaction, unread, jumpToLatest, newMessages, emptyChat,
    userCard, moderation, announcement, safety, comment,
    attach, emoji, keyboard, image, voice, doodle, dice, danmaku, anonymous, compose,
    sticker, stickerStore, starOutline, star,
    contacts, mailbox, notification, trending, findPeople, bookmarks, moments, forum, tasks,
    overview, bank, stocks, shop, lottery, leaderboard,
    user, addFriend, favorite, favorited, location, house,
    music, video, play, pause, stop, skipNext, playlist, musicLibrary, pictureInPicture,
    vote, mute, volume, lyrics, fullscreen, videoOff,
  ];
}
