import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'disposable.dart';
import 'hooks.dart';
import 'models.dart';
import 'platform.dart';
import 'prefs.dart';

/// 扩展可见的宿主门面根接口，见 02-api.md 第 7 节。
abstract interface class RoseHost {
  static const String apiVersion = '1.3.0';

  RoomHost get room;
  MessageHost get message;
  MediaHost get media;
  UserHost get user;
  NetHost get net;
  CryptoHost get crypto;
  StorageHost get storage;
  UiHost get ui;
  WireHost get wire;
  I18nHost get i18n;

  /// 自 1.1.0 起提供。
  PrivacyHost get privacy;

  /// 当前宿主在当前平台提供的全部钩子。自 1.2.0 起提供。
  HookCatalog get hooks;

  /// 设备信息。自 1.2.0 起提供。
  DeviceHost get device;

  /// 主动的系统操作。自 1.2.0 起提供。
  SystemHost get system;

  /// 宿主内置偏好安全读写门面。自 1.3.0 起提供。
  PrefsHost get prefs;
}

/// 房间与连接状态门面（需要 `room.read`）。
abstract interface class RoomHost {
  RoseRoom? get current;
  List<RoseUser> get members;
  String get connectionPhase;
  Stream<RoseRoom?> get changes;
}

/// 公聊与私聊消息门面。
abstract interface class MessageHost {
  /// 需要 `message.send`。受速率限制。走宿主正常发送路径，但不进 `message.send` 管线。
  Future<String> sendPublic(String text);

  /// 需要 `message.send`。受速率限制。
  Future<void> sendPrivate(String peerUid, String text);

  /// 需要 `message.read`。返回最近最多 [limit] 条消息，按时间升序。
  List<RoseMessageRef> recentPublic({int limit = 50});

  /// 需要 `message.read`。返回与 [peerUid] 最近最多 [limit] 条私聊消息，按时间升序。
  List<RoseMessageRef> recentPrivate(String peerUid, {int limit = 50});
}

/// 房间媒体与点播门面。
abstract interface class MediaHost {
  RoseMedia? get current;
  List<RoseQueueItem> get queue;
  Stream<RoseMedia?> get currentChanges;

  /// 当前是否允许点播；不允许时 `reason` 给出可直接展示的原因。
  ({bool allowed, String? reason}) get canRequest;

  /// 点播一条已经解析出播放地址的媒体（需要 `media.request`）。
  Future<void> request(MediaRequest r);

  /// 交给服务器按站点解析哔哩哔哩（需要 `media.request`）。
  Future<void> requestBilibili(String bvidOrAid, {int page = 1});

  /// 交给服务器按站点解析 YouTube（需要 `media.request`）。
  Future<void> requestYoutube(String videoId);

  /// 把链接交给宿主多平台解析。返回错误文案，成功返回 `null`（需要 `media.request`）。
  /// 注意：它与上面两个方法都依赖蔷薇官方的解析服务，官方接口不可用时它们也不可用。
  Future<String?> requestLink(String url);

  /// 探测一个媒体直链的类型、标题与时长（需要 `media.request`）。
  /// 只发 HEAD 与带 Range 的 GET，最多读取开头 256 KB，超时 8 秒；禁止回环与私有网段。
  Future<MediaProbe> probe(Uri url);

  /// 批量点播。宿主排队、按 [interval] 节流、可取消（需要 `media.request`）。
  MediaBatchHandle requestBatch(
    int total,
    Future<MediaRequest?> Function(int index) resolve, {
    Duration interval = const Duration(seconds: 2),
  });

  /// 进度控制（需要 `media.control` 且当前允许调整进度）。
  Future<void> seekRelative(int deltaSec);
  Future<void> seekAbsolute(int positionSec);
  bool get canSeek;

  /// 以下均需要 `media.control`。
  Future<void> cutCurrent();
  Future<void> removeFromQueue(String queueKey);
  Future<void> refreshQueue();
}

/// 批量点播的观察与取消句柄。
abstract interface class MediaBatchHandle implements Disposable {
  int get total;
  int get sent;
  Stream<int> get progress;
  Future<void> get done;
  void cancel();
}

/// 用户公开资料门面（需要 `user.read`）。不含任何凭据或指纹。
abstract interface class UserHost {
  RoseUser? get self;
  RoseUser? byUid(String uid);

  /// 是否在线。自 1.2.0 起提供。
  bool isOnline(String uid);

  /// 按昵称或 uid 搜索已知用户，别名同样参与匹配。自 1.2.0 起提供。
  List<RoseUser> search(String query, {int limit = 20});

  /// 公开资料，走宿主 whois 缓存；查不到时返回 `null`。自 1.2.0 起提供。
  Future<RoseUserProfile?> profile(String uid);

  /// 上下线变化，推送 uid。自 1.2.0 起提供。
  Stream<String> get presenceChanges;
}

/// 白名单 HTTPS 网络门面（需要 `net`）。
abstract interface class NetHost {
  Future<NetResponse> get(
    Uri url, {
    Map<String, String>? headers,
    NetResponseType type = NetResponseType.text,
    Duration? timeout,
  });

  Future<NetResponse> post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    NetResponseType type = NetResponseType.text,
    Duration? timeout,
  });

  Future<NetResponse> head(
    Uri url, {
    Map<String, String>? headers,
    Duration? timeout,
  });

  Future<NetResponse> put(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    NetResponseType type = NetResponseType.text,
    Duration? timeout,
  });

  Future<NetResponse> delete(
    Uri url, {
    Map<String, String>? headers,
    NetResponseType type = NetResponseType.text,
    Duration? timeout,
  });
}

/// 加密门面（无需权限）。
abstract interface class CryptoHost {
  Uint8List randomBytes(int length);
  String md5Hex(List<int> data);
  String sha256Hex(List<int> data);
  Uint8List hmacSha256(List<int> key, List<int> data);
  Future<Uint8List> pbkdf2Sha256(
    List<int> password,
    List<int> salt, {
    required int iterations,
    required int bits,
  });
  Future<Uint8List> aesGcmEncrypt(
    List<int> key,
    List<int> nonce,
    List<int> plaintext, {
    List<int>? aad,
  });
  Future<Uint8List> aesGcmDecrypt(
    List<int> key,
    List<int> nonce,
    List<int> ciphertextWithTag, {
    List<int>? aad,
  });
  Future<Uint8List> aesCbcEncrypt(
    List<int> key,
    List<int> iv,
    List<int> plaintext,
  );
  Future<Uint8List> aesCbcDecrypt(
    List<int> key,
    List<int> iv,
    List<int> ciphertext,
  );
  Future<bool> ed25519Verify(
    List<int> publicKey,
    List<int> message,
    List<int> signature,
  );

  /// 大数模幂，参数与返回值都是十六进制字符串。给需要裸 RSA 的协议用。
  String modPowHex(String baseHex, String exponentHex, String modulusHex);
}

/// 扩展私有存储门面（无需权限，上限 32 MB）。
abstract interface class StorageHost {
  T? get<T>(String key);
  Future<void> set(String key, Object? value);
  Future<void> remove(String key);
  List<String> get keys;
  Stream<String> get changes;

  Future<Uint8List?> readFile(String path);
  Future<void> writeFile(String path, List<int> bytes);
  Future<void> deleteFile(String path);
  Future<int> usageBytes();
}

/// 界面交互与通知门面。
abstract interface class UiHost {
  void toast(String message);

  Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = '确定',
    bool destructive = false,
  });

  Future<T?> showModal<T>(
    BuildContext context, {
    required String title,
    required WidgetBuilder builder,
    double maxDialogWidth = 560,
  });

  /// 大面板：桌面端 1000x680 居中窗口（视口不足 824x544 时全屏），手机端全屏页面。
  Future<T?> showPanel<T>(
    BuildContext context, {
    required String title,
    required WidgetBuilder builder,
  });

  /// 交给系统浏览器，先弹确认。
  Future<void> openUrl(Uri url);

  /// 需要 `clipboard.write`。
  Future<void> copyText(String text);

  /// 需要 `clipboard.read`。只能在用户手势触发的回调里调用，否则抛 `PermissionDenied`。
  Future<String?> readClipboardText();

  /// 需要 `notify`。受速率限制。
  Future<void> notify({required String title, required String body});

  /// 打开用户资料页。自 1.2.0 起提供。
  void openProfile(String uid);

  /// 打开与该用户的私聊。自 1.2.0 起提供。
  void openPrivateChat(String uid);

  /// 在当前输入框插入对该用户的提及（使用原昵称）。自 1.2.0 起提供。
  void insertMention(String uid);
}

/// 原始协议帧发送门面。
abstract interface class WireHost {
  /// 需要 `wire.write`。以 `*` 开头的帧（登录帧）一律拒绝。
  void send(String frame);
}

/// 国际化与语言包查询门面（无需权限）。
abstract interface class I18nHost {
  /// 当前生效的语言代码（如 `zh_CN`、`zh_TW`、`en_US` 或扩展新增语言）。
  String get localeCode;

  /// 语言切换时推送新语言代码。
  Stream<String> get changes;

  /// 按键查找当前语言译文（支持 `{param}` 占位符插值，缺失时回退或返回原键）。
  String tr(String key, [Map<String, String>? params]);
}

/// 用户隐私偏好的只读门面（无需权限）。
///
/// 值由宿主“设置 · 隐私”里的开关决定，扩展只能读取，不能修改。
abstract interface class PrivacyHost {
  /// 蔷薇官方翻译不可用时，是否允许把待翻译的文本交给第三方公共翻译服务（如 MyMemory）。
  /// 默认关闭。扩展应在每次发出这类请求前读取，而不是缓存激活时的值。
  bool get allowPublicTranslationFallback;

  /// [allowPublicTranslationFallback] 变化时推送新值。
  Stream<bool> get allowPublicTranslationFallbackChanges;
}
