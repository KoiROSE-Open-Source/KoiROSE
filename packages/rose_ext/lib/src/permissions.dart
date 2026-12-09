/// 扩展权限定义与拒绝异常（纯 Dart，不依赖 Flutter）。
enum RosePermission {
  roomRead('room.read', '读取房间信息', '能看到你所在的房间、在线成员与连接状态。'),
  messageRead('message.read', '读取消息', '能看到你所在房间的公屏消息与你的私聊消息。'),
  messageSend('message.send', '发送消息', '能以你的身份发言。每分钟最多 6 条，由宿主限制。'),
  messageIntercept('message.intercept', '改写你发出的消息', '能在消息发出前修改或拦下它。'),
  messageRender('message.render', '修改消息显示', '能改变消息气泡的外观，不会改动消息内容。'),
  mediaRead('media.read', '读取播放状态', '能看到当前播放的媒体与待播队列。'),
  mediaRequest('media.request', '点播媒体', '能以你的身份向房间点播音乐与视频。'),
  mediaControl('media.control', '控制播放', '能切歌、调整进度、管理待播队列。'),
  userRead('user.read', '读取用户资料', '能看到你和其他用户的公开资料。'),
  net('net', '访问网络', '只能访问它声明的这些网站。'),
  notify('notify', '发送系统通知', '能弹出系统通知，遵循你的免打扰设置。'),
  clipboard('clipboard.write', '写入剪贴板', '能把文本复制到剪贴板。'),
  clipboardRead('clipboard.read', '读取剪贴板', '在你触发它的命令时，读取剪贴板里的文本。'),
  wireRead('wire.read', '读取原始协议帧', '能看到客户端与服务器之间的全部原始数据，登录数据除外。'),
  wireWrite('wire.write', '发送原始协议帧', '能直接向服务器发送任意指令。请只授予你完全信任的扩展。'),
  eventIntercept('event.intercept', '拦截与改写收到的事件',
      '能在客户端处理之前拦下或改写收到的消息与事件，例如隐藏一条消息或改动它的内容。'),
  uiDecorate('ui.decorate', '改变应用界面',
      '能包裹或替换它声明的界面区域，或在整个应用上方显示叠层。'),
  systemIntegrate('system.integrate', '与系统集成',
      '能改变应用在窗口之外的样子，例如应用图标、角标、通知外观、托盘与系统快捷方式。'),
  hostPatch('host.patch', '修改应用的系统级行为',
      '能改变应用与系统的交互方式，例如通知栏播放信息、打开链接的方式，以及部分原生参数。'),
  prefsRead('prefs.read', '读取应用偏好设置',
      '能读取它声明的客户端内置偏好（如欢迎文案），并监听变化；无法读取账号密码、登录凭据或聊天记录。'),
  prefsWrite('prefs.write', '修改应用偏好设置',
      '能修改它声明的客户端内置偏好（如欢迎文案）并立即生效；无法修改账号密码或安全设置。');

  const RosePermission(this.key, this.label, this.explanation);

  final String key;
  final String label;
  final String explanation;

  /// 授权框里是否用警示色展示。
  bool get isSensitive =>
      this == messageSend ||
      this == messageIntercept ||
      this == wireRead ||
      this == wireWrite ||
      this == mediaControl ||
      this == eventIntercept ||
      this == uiDecorate ||
      this == systemIntegrate ||
      this == hostPatch ||
      this == prefsWrite;

  static final Map<String, RosePermission> _byKey = {
    for (final p in values) p.key: p,
  };

  /// 按权限键查找，未知键返回 `null`。
  static RosePermission? tryFromKey(String key) => _byKey[key];

  /// 按权限键查找，未知键抛 [FormatException] 并指出键名。
  static RosePermission fromKey(String key) {
    final found = _byKey[key];
    if (found == null) {
      throw FormatException('未知的权限键: "$key"');
    }
    return found;
  }
}

/// 扩展调用未获授予权限的管线或门面时抛出。
///
/// 不计入扩展错误计数。
final class PermissionDenied implements Exception {
  const PermissionDenied(this.permission, [this.detail]);

  final RosePermission permission;
  final String? detail;

  @override
  String toString() {
    if (detail != null && detail!.isNotEmpty) {
      return 'PermissionDenied(${permission.key}): $detail';
    }
    return 'PermissionDenied(${permission.key})';
  }
}
