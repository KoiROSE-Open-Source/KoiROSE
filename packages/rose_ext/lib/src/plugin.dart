import 'dart:async';

import 'contributions.dart';
import 'disposable.dart';
import 'events.dart';
import 'hooks.dart';
import 'manifest.dart';
import 'models.dart';
import 'platform.dart';
import 'rose_host.dart';

/// 扩展入口接口。内置扩展与第三方扩展实现同一接口。
abstract interface class RosePlugin {
  /// 内置扩展在代码里写死；第三方扩展由宿主从 manifest.json 读出后注入。
  PluginManifest get manifest;

  /// 登记管线、位置、命令。可以是异步的，但不要在这里做网络请求。
  FutureOr<void> activate(RoseContext ctx);
}

/// 扩展可用的六条管线注册接口。
abstract interface class RosePipelines {
  /// 原始入站帧。[prefixes] 必填且非空：只在帧以其中某个前缀开头时调用。
  Disposable wireIn(
    List<String> prefixes,
    String? Function(String frame) handler, {
    int order = 0,
  });

  /// 原始出站帧。[prefixes] 必填且非空：只在帧以其中某个前缀开头时调用。
  Disposable wireOut(
    List<String> prefixes,
    String? Function(String frame) handler, {
    int order = 0,
  });

  /// 事件投影。[types] 必填且非空。返回 `null` 表示吞掉该事件，宿主不再处理。
  Disposable event(
    List<String> types,
    RoseEvent? Function(RoseEvent e) handler, {
    int order = 0,
  });

  /// 发送前。可异步，单处理器 3 秒超时。
  Disposable messageSend(
    FutureOr<OutgoingMessage?> Function(OutgoingMessage m) handler, {
    int order = 0,
  });

  /// 解析后、渲染前。
  Disposable messageParse(
    RoseMessageContent? Function(RoseMessageContent c) handler, {
    int order = 0,
  });

  /// 系统通知发出前。
  Disposable notification(
    RoseNotification? Function(RoseNotification n) handler, {
    int order = 0,
  });
}

/// 扩展声明式设置的读写接口。
abstract interface class RoseSettings {
  /// 读取当前值；未设置时返回声明的默认值。
  T get<T>(String key);

  Future<void> set(String key, Object? value);

  /// 全部恢复默认。
  Future<void> reset();

  /// 发生变化的设置键流。
  Stream<String> get changes;

  /// 导出全部非敏感设置。
  Map<String, Object?> export();

  /// 导入设置；忽略未声明的键与类型不符的值。
  Future<void> import(Map<String, Object?> values);

  /// 为 [ActionSetting] 提供运行时的副标题与按钮文字；传 `null` 恢复声明值。
  void describe(String key, {String? subtitle, String? buttonLabel});
}

/// 每个扩展激活时拿到的上下文，持有该扩展的权限边界、门面、管线与回收袋。
abstract interface class RoseContext {
  PluginManifest get manifest;

  /// 带权限检查与速率限制的宿主门面。
  RoseHost get host;

  /// 六条管线。
  RosePipelines get pipelines;

  /// 界面位置注册表。
  RoseSlots get slots;

  /// 声明式设置的当前值与变化通知。
  RoseSettings get settings;

  /// 把任意资源交给上下文，停用时一并回收。
  T own<T extends Disposable>(T resource);

  /// 便捷方法：登记定时器，停用时自动取消。
  Disposable every(Duration period, void Function() tick);

  /// 便捷方法：登记流订阅，停用时自动取消。
  Disposable listen<T>(Stream<T> stream, void Function(T) onData);

  /// 写入该扩展的日志，出现在详情页“运行状况”里。
  void log(String message, {RoseLogLevel level = RoseLogLevel.info});

  /// 参与一个钩子，扩展停用时自动撤销。
  ///
  /// 钩子必须写在清单的 `contributes.hooks` 里，需要权限的还要已获授权。
  /// 当前宿主或平台不提供这个钩子时返回空的 [Disposable]，并在运行状况里记一条提示。
  Disposable hook<I, O>(Hook<I, O> hook, Middleware<I, O> middleware, {int order = 0});

  /// 参数钩子的简写，等价于 `hook(t, (_, next) => value)`。
  Disposable tune<T>(Hook<void, T> t, T value, {int order = 0});

  /// 声明带缓存的钩子结果已经变化。[keys] 为空表示全部失效。
  void invalidate(Hook<Object?, Object?> hook, [Iterable<Object> keys = const []]);

  /// 扩展包里的资源。
  RoseAssets get assets;
}
