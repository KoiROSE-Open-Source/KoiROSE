import 'permissions.dart';

/// 扩展可见的稳定事件投影（纯 Dart，不依赖宿主模型或 Flutter）。
final class RoseEvent {
  const RoseEvent(this.type, this.data);

  final String type;

  /// 只含 JSON 可表达的值。
  final Map<String, Object?> data;

  RoseEvent copyWith({Map<String, Object?>? data}) =>
      RoseEvent(type, data ?? this.data);

  Map<String, Object?> toJson() => {
        'type': type,
        'data': Map<String, Object?>.of(data),
      };
}

/// 第一版投影的事件类型常量及其所需权限映射表，见 02-api.md 第 5.1 节。
abstract final class RoseEventTypes {
  static const String connectionPhase = 'connection.phase';
  static const String roomEntered = 'room.entered';
  static const String roomUserJoined = 'room.user.joined';
  static const String roomUserLeft = 'room.user.left';
  static const String messagePublic = 'message.public';
  static const String messagePrivate = 'message.private';
  static const String messageRevoked = 'message.revoked';
  static const String mediaChanged = 'media.changed';
  static const String mediaQueue = 'media.queue';
  static const String danmaku = 'danmaku';

  /// 事件类型 -> 订阅该事件所需的权限。
  static const Map<String, RosePermission> requiredPermissions = {
    connectionPhase: RosePermission.roomRead,
    roomEntered: RosePermission.roomRead,
    roomUserJoined: RosePermission.roomRead,
    roomUserLeft: RosePermission.roomRead,
    messagePublic: RosePermission.messageRead,
    messagePrivate: RosePermission.messageRead,
    messageRevoked: RosePermission.messageRead,
    mediaChanged: RosePermission.mediaRead,
    mediaQueue: RosePermission.mediaRead,
    danmaku: RosePermission.messageRead,
  };

  /// 第一版全部已定义事件类型的集合。
  static const Set<String> all = {
    connectionPhase,
    roomEntered,
    roomUserJoined,
    roomUserLeft,
    messagePublic,
    messagePrivate,
    messageRevoked,
    mediaChanged,
    mediaQueue,
    danmaku,
  };

  /// 返回订阅 [type] 所需的权限；未知事件类型返回 `null`。
  static RosePermission? permissionFor(String type) =>
      requiredPermissions[type];
}
