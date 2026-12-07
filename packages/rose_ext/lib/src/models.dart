import 'dart:convert';
import 'dart:typed_data';

// 扩展可见的不可变数据类（纯 Dart，不依赖宿主任何文件，也不依赖 Flutter）。

enum MessageTarget { public, private }

/// 扩展日志级别。
enum RoseLogLevel { debug, info, warn, error }

/// 房间投影。
final class RoseRoom {
  const RoseRoom({
    required this.id,
    required this.name,
    this.memberCount = 0,
  });

  final String id;
  final String name;
  final int memberCount;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'memberCount': memberCount,
      };

  @override
  bool operator ==(Object other) =>
      other is RoseRoom &&
      other.id == id &&
      other.name == name &&
      other.memberCount == memberCount;

  @override
  int get hashCode => Object.hash(id, name, memberCount);
}

/// 用户公开资料投影，不含任何凭据、密码哈希、应用锁或设备指纹。
final class RoseUser {
  const RoseUser({
    required this.uid,
    required this.name,
    this.avatarUrl = '',
    this.color = '',
  });

  final String uid;
  final String name;
  final String avatarUrl;
  final String color;

  Map<String, Object?> toJson() => {
        'uid': uid,
        'name': name,
        'avatarUrl': avatarUrl,
        'color': color,
      };

  @override
  bool operator ==(Object other) =>
      other is RoseUser &&
      other.uid == uid &&
      other.name == name &&
      other.avatarUrl == avatarUrl &&
      other.color == color;

  @override
  int get hashCode => Object.hash(uid, name, avatarUrl, color);
}

/// 消息的只读视图。
///
/// [text] 与 [raw] 只有在扩展持有 `message.read` 时才有值，否则为空串。
final class RoseMessageRef {
  const RoseMessageRef({
    required this.id,
    required this.target,
    this.peerUid,
    required this.senderUid,
    required this.senderName,
    this.text = '',
    this.raw = '',
    this.isSelf = false,
  });

  final String id;
  final MessageTarget target;
  final String? peerUid;
  final String senderUid;
  final String senderName;
  final String text;
  final String raw;
  final bool isSelf;

  /// 返回一份抹去正文的副本，用于未授予 `message.read` 权限的扩展。
  RoseMessageRef redacted() => RoseMessageRef(
        id: id,
        target: target,
        peerUid: peerUid,
        senderUid: senderUid,
        senderName: senderName,
        text: '',
        raw: '',
        isSelf: isSelf,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'target': target.name,
        'peerUid': peerUid,
        'senderUid': senderUid,
        'senderName': senderName,
        'text': text,
        'raw': raw,
        'isSelf': isSelf,
      };
}

/// 当前播放媒体的不可变快照。
///
/// [requesterIsSelf] 用于“他人点播时不自动续播”一类的判断。
final class RoseMedia {
  const RoseMedia({
    required this.url,
    required this.title,
    required this.artist,
    required this.coverUrl,
    required this.requesterName,
    required this.requesterIsSelf,
    required this.durationSec,
    required this.positionSec,
    required this.isVideo,
    required this.platformCode,
  });

  final String url;
  final String title;
  final String artist;
  final String coverUrl;
  final String requesterName;
  final bool requesterIsSelf;
  final double durationSec;
  final double positionSec;
  final bool isVideo;
  final String platformCode;

  Map<String, Object?> toJson() => {
        'url': url,
        'title': title,
        'artist': artist,
        'coverUrl': coverUrl,
        'requesterName': requesterName,
        'requesterIsSelf': requesterIsSelf,
        'durationSec': durationSec,
        'positionSec': positionSec,
        'isVideo': isVideo,
        'platformCode': platformCode,
      };
}

/// 待播队列中的单条媒体项。
final class RoseQueueItem {
  const RoseQueueItem({
    required this.title,
    required this.artist,
    required this.requester,
    required this.durationSec,
    required this.coverUrl,
    this.queueKey = '',
  });

  final String title;
  final String artist;
  final String requester;
  final double durationSec;
  final String coverUrl;
  final String queueKey;

  Map<String, Object?> toJson() => {
        'title': title,
        'artist': artist,
        'requester': requester,
        'durationSec': durationSec,
        'coverUrl': coverUrl,
        'queueKey': queueKey,
      };
}

/// 即将发送的消息草稿（用于 `message.send` 管线）。
final class OutgoingMessage {
  const OutgoingMessage({
    required this.text,
    required this.target,
    this.peerUid,
    this.anonymous = false,
  });

  final String text;
  final MessageTarget target;
  final String? peerUid;
  final bool anonymous;

  OutgoingMessage copyWith({String? text}) => OutgoingMessage(
        text: text ?? this.text,
        target: target,
        peerUid: peerUid,
        anonymous: anonymous,
      );

  Map<String, Object?> toJson() => {
        'text': text,
        'target': target.name,
        'peerUid': peerUid,
        'anonymous': anonymous,
      };
}

/// 消息中解析出的音视频链接投影。
final class RoseMediaLink {
  const RoseMediaLink({
    required this.url,
    required this.isVideo,
    this.formatLabel = '',
    this.displayName = '',
    this.thumbnailUrl = '',
    this.audioTrackUrl = '',
    this.subtitleUrl = '',
  });

  final String url;
  final bool isVideo;
  final String formatLabel;
  final String displayName;
  final String thumbnailUrl;
  final String audioTrackUrl;
  final String subtitleUrl;

  Map<String, Object?> toJson() => {
        'url': url,
        'isVideo': isVideo,
        'formatLabel': formatLabel,
        'displayName': displayName,
        'thumbnailUrl': thumbnailUrl,
        'audioTrackUrl': audioTrackUrl,
        'subtitleUrl': subtitleUrl,
      };
}

/// 解析后、渲染前的消息内容（用于 `message.parse` 管线）。
final class RoseMessageContent {
  const RoseMessageContent({
    required this.text,
    this.images = const [],
    this.mediaLinks = const [],
    this.isMonospace = false,
  });

  final String text;
  final List<String> images;
  final List<RoseMediaLink> mediaLinks;
  final bool isMonospace;

  RoseMessageContent copyWith({
    String? text,
    List<String>? images,
  }) =>
      RoseMessageContent(
        text: text ?? this.text,
        images: images == null ? this.images : List<String>.unmodifiable(images),
        mediaLinks: mediaLinks,
        isMonospace: isMonospace,
      );

  Map<String, Object?> toJson() => {
        'text': text,
        'images': List<String>.of(images),
        'mediaLinks': [for (final l in mediaLinks) l.toJson()],
        'isMonospace': isMonospace,
      };
}

/// 系统通知草稿（用于 `notification` 管线）。
final class RoseNotification {
  const RoseNotification({
    required this.title,
    required this.body,
    required this.kind,
  });

  final String title;
  final String body;

  /// `message` | `mention` | `keyword` | `interaction` | `moderation`
  final String kind;

  RoseNotification copyWith({String? title, String? body}) => RoseNotification(
        title: title ?? this.title,
        body: body ?? this.body,
        kind: kind,
      );

  Map<String, Object?> toJson() => {
        'title': title,
        'body': body,
        'kind': kind,
      };
}

/// 点播协议的平台码，对应 07-media-station.md 第 3.1 节。
enum MediaPlatform {
  music('=0', '=0'),
  video('=1', '=1'),
  netease('@0', '@0'),
  xiami('@1', '@1'),
  qq('@2', '@2'),
  qianqian('@3', '@3'),
  kugou('@4', '@4'),
  ximalaya('@5', '@5'),
  lizhi('@6', '@6'),
  echo('@7', '@7'),
  fiveSing('@8', '@8'),
  iqiyi('*0', '!0'),
  tencentVideo('*1', '!1'),
  youtube('*2', '!2'),
  bilibili('*3', '!3'),
  mangoTv('*4', '!4'),
  tiktok('*5', '!5'),
  kuaishou('*6', '!6'),
  neteaseMv('*7', '!7'),
  bilibiliLive('*8', '!8');

  const MediaPlatform(this.cardCode, this.eventCode);

  /// 卡片消息里使用的平台码。
  final String cardCode;

  /// 播放指令里使用的平台码；视频站点以 `!` 开头。
  final String eventCode;
}

/// 扩展向宿主发起的点播请求。
final class MediaRequest {
  const MediaRequest({
    required this.url,
    required this.title,
    required this.artist,
    required this.coverUrl,
    required this.durationSec,
    this.originUrl,
    this.platform = MediaPlatform.music,
    this.isVideo = false,
    this.lyrics,
    this.bitRate,
    this.colorHex = '000000',
    this.announce = true,
  });

  /// 可直接播放的地址；视频可带 `#audio=<音轨地址>`。
  final String url;
  final String title;
  final String artist;
  final String coverUrl;
  final double durationSec;

  /// 来源页地址，未提供时由宿主回落为 [url]。
  final String? originUrl;
  final MediaPlatform platform;
  final bool isVideo;

  /// LRC 歌词文本，仅音乐使用。
  final String? lyrics;

  /// 音乐为码率（如 320），视频为清晰度代码（如 1080、112）。
  final int? bitRate;

  /// 卡片底色十六进制（不含 `#`）。
  final String colorHex;

  /// 是否在播放指令前发送点播卡片消息。
  final bool announce;

  Map<String, Object?> toJson() => {
        'url': url,
        'title': title,
        'artist': artist,
        'coverUrl': coverUrl,
        'durationSec': durationSec,
        'originUrl': originUrl,
        'platform': platform.name,
        'platformCardCode': platform.cardCode,
        'platformEventCode': platform.eventCode,
        'isVideo': isVideo,
        'lyrics': lyrics,
        'bitRate': bitRate,
        'colorHex': colorHex,
        'announce': announce,
      };
}

/// 直链媒体探测结果（由宿主 `MediaHost.probe` 返回）。
final class MediaProbe {
  const MediaProbe({
    required this.isMedia,
    this.isVideo = false,
    this.isLive = false,
    this.title,
    this.artist,
    this.durationSec,
  });

  final bool isMedia;
  final bool isVideo;
  final bool isLive;
  final String? title;
  final String? artist;
  final double? durationSec;

  Map<String, Object?> toJson() => {
        'isMedia': isMedia,
        'isVideo': isVideo,
        'isLive': isLive,
        'title': title,
        'artist': artist,
        'durationSec': durationSec,
      };
}

/// 网络请求期望的响应体格式。
enum NetResponseType { text, json, bytes }

/// 经宿主白名单代理返回的 HTTP 响应。
final class NetResponse {
  NetResponse({
    required this.status,
    required Map<String, String> headers,
    this.text = '',
    Uint8List? bytes,
    this.finalUrl,
  })  : headers = Map<String, String>.unmodifiable(headers),
        bytes = bytes ?? Uint8List(0);

  final int status;

  /// 小写响应头键；多值 `set-cookie` 以 `\n` 连接。
  final Map<String, String> headers;
  final String text;
  final Uint8List bytes;

  /// 跟随重定向后最终到达的地址（未重定向时为原始请求地址）。
  final Uri? finalUrl;

  bool _jsonDecoded = false;
  Object? _jsonCache;

  /// 将 [text] 解码为 JSON 对象（首次访问时惰性解码）。
  Object? get json {
    if (!_jsonDecoded) {
      _jsonDecoded = true;
      _jsonCache = text.isEmpty ? null : jsonDecode(text);
    }
    return _jsonCache;
  }

  Map<String, Object?> toJson() => {
        'status': status,
        'headers': Map<String, String>.of(headers),
        'text': text,
        'byteLength': bytes.length,
      };
}

/// 单个扩展存储超过 32 MB 配额时抛出。
final class StorageQuotaExceeded implements Exception {
  const StorageQuotaExceeded({
    required this.extensionId,
    required this.limitBytes,
    required this.attemptedBytes,
  });

  final String extensionId;
  final int limitBytes;
  final int attemptedBytes;

  @override
  String toString() =>
      'StorageQuotaExceeded($extensionId: $attemptedBytes > $limitBytes bytes)';
}
