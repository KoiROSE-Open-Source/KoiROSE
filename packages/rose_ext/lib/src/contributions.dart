import 'dart:async';

import 'package:flutter/widgets.dart';

import 'disposable.dart';
import 'models.dart';
import 'slot_types.dart';

/// 具名位置的包裹构建器签名。
typedef SlotWrapBuilder = Widget Function(
  BuildContext context,
  Widget child,
  SlotArgs args,
);

/// 具名位置的替换构建器签名。
typedef SlotReplaceBuilder = Widget Function(
  BuildContext context,
  SlotArgs args,
);

/// 扩展向界面位置注册贡献的接口。
abstract interface class RoseSlots {
  /// 追加一个带类型条目。
  Disposable add<T extends Object>(
    SlotKey<T> key,
    T contribution, {
    int order = 0,
  });

  /// 包裹一个具名位置的子树。builder 收到原子树，返回新子树。
  Disposable wrap(
    String slotName,
    SlotWrapBuilder builder, {
    int order = 0,
  });

  /// 替换一个具名位置的子树。同一位置多个替换时 order 最大者生效。
  Disposable replace(
    String slotName,
    SlotReplaceBuilder builder, {
    int order = 0,
  });
}

/// 全部内置带类型的位置键常量。
abstract final class Slots {
  static const paletteCommands = SlotKey<RoseCommand>('palette.commands');
  static const messageActions =
      SlotKey<MessageActionContribution>('message.actions');
  static const composerTools =
      SlotKey<ComposerToolContribution>('composer.tools');
  static const messageBody = SlotKey<MessageBodyContribution>('message.body');
  static const settingsPages =
      SlotKey<SettingsPageContribution>('settings.pages');
  static const spaces = SlotKey<SpaceContribution>('spaces');
  static const overlay = SlotKey<OverlayContribution>('overlay');
  static const shortcuts = SlotKey<ShortcutContribution>('shortcuts');
  static const gestures = SlotKey<GestureContribution>('gestures');
  static const locales = SlotKey<LocalePackContribution>('locales');
}

/// 扩展可使用的标准图标集合（显式引用常量以规避发布构建的图标树摇）。
abstract final class RoseIcons {
  static const IconData wavingHand =
      IconData(0xf057b, fontFamily: 'MaterialIcons');
  static const IconData musicNote =
      IconData(0xe415, fontFamily: 'MaterialIcons');
  static const IconData translate =
      IconData(0xe67b, fontFamily: 'MaterialIcons');
  static const IconData note = IconData(0xe602, fontFamily: 'MaterialIcons');
  static const IconData terminal =
      IconData(0xe63c, fontFamily: 'MaterialIcons');
  static const IconData extension =
      IconData(0xe249, fontFamily: 'MaterialIcons');
  static const IconData search = IconData(0xe567, fontFamily: 'MaterialIcons');
  static const IconData star = IconData(0xe5f9, fontFamily: 'MaterialIcons');
  static const IconData starBorder =
      IconData(0xe5fa, fontFamily: 'MaterialIcons');
  static const IconData tune = IconData(0xe684, fontFamily: 'MaterialIcons');
  static const IconData delete = IconData(0xe1b9, fontFamily: 'MaterialIcons');
  static const IconData refresh = IconData(0xe514, fontFamily: 'MaterialIcons');
  static const IconData info = IconData(0xe33c, fontFamily: 'MaterialIcons');
  static const IconData keyboard =
      IconData(0xe35f, fontFamily: 'MaterialIcons');
  static const IconData copy = IconData(0xe190, fontFamily: 'MaterialIcons');
  static const IconData send = IconData(0xe571, fontFamily: 'MaterialIcons');
  static const IconData playArrow =
      IconData(0xe4cb, fontFamily: 'MaterialIcons');
  static const IconData pause = IconData(0xe476, fontFamily: 'MaterialIcons');
  static const IconData stop = IconData(0xe604, fontFamily: 'MaterialIcons');
  static const IconData skipNext =
      IconData(0xe5b2, fontFamily: 'MaterialIcons');
  static const IconData queueMusic =
      IconData(0xe4fa, fontFamily: 'MaterialIcons');
  static const IconData playlistPlay =
      IconData(0xe4d6, fontFamily: 'MaterialIcons');
  static const IconData libraryMusic =
      IconData(0xe376, fontFamily: 'MaterialIcons');
  static const IconData album = IconData(0xe075, fontFamily: 'MaterialIcons');
  static const IconData radio = IconData(0xe504, fontFamily: 'MaterialIcons');
  static const IconData liveTv = IconData(0xe384, fontFamily: 'MaterialIcons');
  static const IconData videocam =
      IconData(0xe6a8, fontFamily: 'MaterialIcons');
  static const IconData link = IconData(0xe37c, fontFamily: 'MaterialIcons');
  static const IconData repeat = IconData(0xe51e, fontFamily: 'MaterialIcons');
  static const IconData repeatOne =
      IconData(0xe520, fontFamily: 'MaterialIcons');
  static const IconData shuffle = IconData(0xe5a1, fontFamily: 'MaterialIcons');
  static const IconData add = IconData(0xe047, fontFamily: 'MaterialIcons');
  static const IconData remove = IconData(0xe516, fontFamily: 'MaterialIcons');
  static const IconData close = IconData(0xe16a, fontFamily: 'MaterialIcons');
  static const IconData check = IconData(0xe156, fontFamily: 'MaterialIcons');
  static const IconData checkCircle =
      IconData(0xe159, fontFamily: 'MaterialIcons');
  static const IconData edit = IconData(0xe21a, fontFamily: 'MaterialIcons');
  static const IconData arrowBack =
      IconData(0xe092, fontFamily: 'MaterialIcons');
  static const IconData chevronRight =
      IconData(0xe15f, fontFamily: 'MaterialIcons');
  static const IconData expandMore =
      IconData(0xe246, fontFamily: 'MaterialIcons');
  static const IconData moreVert =
      IconData(0xe404, fontFamily: 'MaterialIcons');
  static const IconData cloud = IconData(0xe16f, fontFamily: 'MaterialIcons');
  static const IconData cloudOff =
      IconData(0xe172, fontFamily: 'MaterialIcons');
  static const IconData sync = IconData(0xe629, fontFamily: 'MaterialIcons');
  static const IconData qrCode = IconData(0xe4f5, fontFamily: 'MaterialIcons');
  static const IconData login = IconData(0xe3b2, fontFamily: 'MaterialIcons');
  static const IconData logout = IconData(0xe3b3, fontFamily: 'MaterialIcons');
  static const IconData person = IconData(0xe491, fontFamily: 'MaterialIcons');
  static const IconData group = IconData(0xe2ef, fontFamily: 'MaterialIcons');
  static const IconData chat = IconData(0xe153, fontFamily: 'MaterialIcons');
  static const IconData notifications =
      IconData(0xe44f, fontFamily: 'MaterialIcons');
  static const IconData warning = IconData(0xe6cb, fontFamily: 'MaterialIcons');
  static const IconData error = IconData(0xe237, fontFamily: 'MaterialIcons');
  static const IconData lock = IconData(0xe3ae, fontFamily: 'MaterialIcons');
  static const IconData visibility =
      IconData(0xe6b4, fontFamily: 'MaterialIcons');
  static const IconData visibilityOff =
      IconData(0xe6b5, fontFamily: 'MaterialIcons');
  static const IconData history = IconData(0xe314, fontFamily: 'MaterialIcons');
  static const IconData bookmark =
      IconData(0xe0e9, fontFamily: 'MaterialIcons');
  static const IconData bookmarkBorder =
      IconData(0xe0eb, fontFamily: 'MaterialIcons');
  static const IconData highlight =
      IconData(0xe311, fontFamily: 'MaterialIcons');
  static const IconData label = IconData(0xe362, fontFamily: 'MaterialIcons');
  static const IconData palette = IconData(0xe46f, fontFamily: 'MaterialIcons');
  static const IconData settings =
      IconData(0xe57f, fontFamily: 'MaterialIcons');
  static const IconData download =
      IconData(0xe201, fontFamily: 'MaterialIcons');
  static const IconData upload = IconData(0xe695, fontFamily: 'MaterialIcons');
  static const IconData folder = IconData(0xe2a3, fontFamily: 'MaterialIcons');
  static const IconData volumeUp =
      IconData(0xe6c5, fontFamily: 'MaterialIcons');
  static const IconData volumeOff =
      IconData(0xe6c4, fontFamily: 'MaterialIcons');
  static const IconData bolt = IconData(0xe0e5, fontFamily: 'MaterialIcons');
  static const IconData favorite =
      IconData(0xe25b, fontFamily: 'MaterialIcons');
  static const IconData favoriteBorder =
      IconData(0xe25c, fontFamily: 'MaterialIcons');
  static const IconData filterList =
      IconData(0xe27b, fontFamily: 'MaterialIcons');

  static const Map<String, IconData> _byName = {
    'wavingHand': wavingHand,
    'waving_hand': wavingHand,
    'musicNote': musicNote,
    'music_note': musicNote,
    'translate': translate,
    'note': note,
    'terminal': terminal,
    'extension': extension,
    'search': search,
    'star': star,
    'starBorder': starBorder,
    'star_border': starBorder,
    'tune': tune,
    'delete': delete,
    'refresh': refresh,
    'info': info,
    'keyboard': keyboard,
    'copy': copy,
    'send': send,
    'playArrow': playArrow,
    'play_arrow': playArrow,
    'pause': pause,
    'stop': stop,
    'skipNext': skipNext,
    'skip_next': skipNext,
    'queueMusic': queueMusic,
    'queue_music': queueMusic,
    'playlistPlay': playlistPlay,
    'playlist_play': playlistPlay,
    'libraryMusic': libraryMusic,
    'library_music': libraryMusic,
    'album': album,
    'radio': radio,
    'liveTv': liveTv,
    'live_tv': liveTv,
    'videocam': videocam,
    'link': link,
    'repeat': repeat,
    'repeatOne': repeatOne,
    'repeat_one': repeatOne,
    'shuffle': shuffle,
    'add': add,
    'remove': remove,
    'close': close,
    'check': check,
    'checkCircle': checkCircle,
    'check_circle': checkCircle,
    'edit': edit,
    'arrowBack': arrowBack,
    'arrow_back': arrowBack,
    'chevronRight': chevronRight,
    'chevron_right': chevronRight,
    'expandMore': expandMore,
    'expand_more': expandMore,
    'moreVert': moreVert,
    'more_vert': moreVert,
    'cloud': cloud,
    'cloudOff': cloudOff,
    'cloud_off': cloudOff,
    'sync': sync,
    'qrCode': qrCode,
    'qr_code': qrCode,
    'login': login,
    'logout': logout,
    'person': person,
    'group': group,
    'chat': chat,
    'notifications': notifications,
    'warning': warning,
    'error': error,
    'lock': lock,
    'visibility': visibility,
    'visibilityOff': visibilityOff,
    'visibility_off': visibilityOff,
    'history': history,
    'bookmark': bookmark,
    'bookmarkBorder': bookmarkBorder,
    'bookmark_border': bookmarkBorder,
    'highlight': highlight,
    'label': label,
    'palette': palette,
    'settings': settings,
    'download': download,
    'upload': upload,
    'folder': folder,
    'volumeUp': volumeUp,
    'volume_up': volumeUp,
    'volumeOff': volumeOff,
    'volume_off': volumeOff,
    'bolt': bolt,
    'favorite': favorite,
    'favoriteBorder': favoriteBorder,
    'favorite_border': favoriteBorder,
    'filterList': filterList,
    'filter_list': filterList,
  };

  /// 根据清单里的图标名查找对应的内置图标，未知名称返回 `null`。
  static IconData? byName(String? name) => name == null ? null : _byName[name];
}

/// 输入栏所在的会话场景。
enum ComposerScope { public, private, communityReply }

/// 当前会话的轻量引用。
final class ConversationRef {
  const ConversationRef.public(String this.roomId)
      : target = MessageTarget.public,
        peerUid = null;

  const ConversationRef.private(String this.peerUid)
      : target = MessageTarget.private,
        roomId = null;

  final MessageTarget target;
  final String? roomId;
  final String? peerUid;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConversationRef &&
          target == other.target &&
          roomId == other.roomId &&
          peerUid == other.peerUid;

  @override
  int get hashCode => Object.hash(target, roomId, peerUid);
}

/// 命令与工具回调里可用的界面上下文。
final class RoseCommandContext {
  const RoseCommandContext({
    required this.context,
    this.conversation,
  });

  final BuildContext context;
  final ConversationRef? conversation;
}

/// 命令面板命令贡献。
final class RoseCommand {
  const RoseCommand({
    required this.id,
    required this.title,
    this.subtitle,
    required this.icon,
    required this.run,
    this.when,
  });

  /// 扩展内唯一；全局标识为 `'<扩展 id>/<id>'`。
  final String id;
  final String title;
  final String? subtitle;
  final IconData icon;
  final FutureOr<void> Function(RoseCommandContext c) run;
  final bool Function(RoseCommandContext c)? when;
}

/// 消息操作菜单项贡献。
final class MessageActionContribution {
  const MessageActionContribution({
    required this.id,
    required this.label,
    required this.icon,
    required this.run,
    this.when,
    this.isDestructive = false,
  });

  final String id;
  final String label;
  final IconData icon;
  final bool Function(RoseMessageRef m)? when;
  final FutureOr<void> Function(RoseCommandContext c, RoseMessageRef m) run;
  final bool isDestructive;
}

/// 输入栏工具格条目贡献。
final class ComposerToolContribution {
  const ComposerToolContribution({
    required this.id,
    required this.label,
    required this.icon,
    this.when,
    this.onTap,
    this.panelBuilder,
  }) : assert(onTap != null || panelBuilder != null);

  final String id;
  final String label;
  final IconData icon;
  final bool Function(ComposerScope s)? when;
  final void Function(RoseCommandContext c, ComposerHandle h)? onTap;

  /// 提供时，点击工具格条目会在工具抽屉里切换到这个内嵌面板。
  final Widget Function(BuildContext context, ComposerHandle h)? panelBuilder;
}

/// 扩展操作当前输入栏的句柄。
abstract interface class ComposerHandle {
  String get text;
  void insertAtCursor(String text);
  void replaceText(String text);
  void send();
  void closeTools();
}

/// 消息正文装饰/替换贡献（需要 `message.render` 权限）。
final class MessageBodyContribution {
  const MessageBodyContribution({
    required this.id,
    required this.build,
  });

  final String id;

  /// 返回 [child] 本身表示不处理这条消息。
  final Widget Function(BuildContext context, RoseMessageRef m, Widget child)
      build;
}

/// 设置页贡献。
final class SettingsPageContribution {
  const SettingsPageContribution({
    required this.id,
    required this.title,
    required this.icon,
    required this.builder,
    this.subtitle,
  });

  final String id;
  final String title;
  final IconData icon;
  final String? subtitle;
  final Widget Function(BuildContext context, {required bool isMobile}) builder;
}

/// 侧栏主空间贡献。
final class SpaceContribution {
  const SpaceContribution({
    required this.id,
    required this.label,
    required this.icon,
    required this.contentBuilder,
    this.sidebarBuilder,
  });

  final String id;
  final String label;
  final IconData icon;
  final WidgetBuilder contentBuilder;
  final WidgetBuilder? sidebarBuilder;
}

/// 根 Stack 浮层贡献。
final class OverlayContribution {
  const OverlayContribution({
    required this.id,
    required this.builder,
  });

  final String id;
  final WidgetBuilder builder;
}

/// 桌面端全局快捷键贡献。
final class ShortcutContribution {
  const ShortcutContribution({
    required this.id,
    required this.label,
    required this.commandId,
    this.defaultActivator,
  });

  final String id;
  final String label;
  final String commandId;
  final SingleActivator? defaultActivator;
}

/// 扩展手势说明贡献（用于在「设置 -> 快捷键与手势」中自动展示）。
final class GestureContribution {
  const GestureContribution({
    required this.id,
    required this.gesture,
    required this.description,
    this.platforms,
  });

  final String id;
  final String gesture;
  final String description;

  /// 可选平台限制（如 `['desktop']`、`['mobile']`、`['windows']`），留空表示全平台可见。
  final List<String>? platforms;
}

/// 扩展语言包贡献：可新增语言（如 `ja_JP`），或为内置语言（`zh_CN` / `zh_TW` / `en_US`）
/// 补充/覆盖词条及本地化扩展自身界面文案。
final class LocalePackContribution {
  const LocalePackContribution({
    required this.localeCode,
    required this.strings,
    this.displayName,
    this.fallbackLocale,
  });

  /// 目标语言代码（如 `zh_CN`、`zh_TW`、`en_US`、`ja_JP`）。
  final String localeCode;

  /// 新增语言在「设置 -> 语言」中展示的名称（如 `日本語 (ja-JP)`）。
  final String? displayName;

  /// 缺失词条时的回退语言代码（如 `en_US` 或 `zh_CN`）。
  final String? fallbackLocale;

  /// 词条键值映射（支持 `{param}` 占位符）。
  final Map<String, String> strings;
}
