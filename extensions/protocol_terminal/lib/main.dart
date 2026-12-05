import 'package:flutter/material.dart';
import 'package:rose_ext/rose_ext.dart';
import 'package:rose_ext/ui.dart';

/// 第三方扩展入口。
RosePlugin createPlugin() => ProtocolTerminalPlugin();

/// 协议终端日志条（只记录扩展管线观察到的帧，登录帧已在宿主底层绕行）。
class ProtocolFrameLog {
  const ProtocolFrameLog({
    required this.timestamp,
    required this.direction,
    required this.rawFrame,
    required this.displayText,
    required this.isEcho,
  });

  final DateTime timestamp;

  /// `'rx'` 或 `'tx'`
  final String direction;
  final String rawFrame;
  final String displayText;

  /// 是否属于指令回显（`rx` 以 `a` 开头，或经本终端发送的 `tx` 指令）。
  final bool isEcho;
}

/// 协议终端状态控制器（基于 `ChangeNotifier` 供界面响应更新）。
class ProtocolTerminalStore extends ChangeNotifier {
  static const int maxEntries = 200;

  final List<ProtocolFrameLog> _logs = <ProtocolFrameLog>[];
  String? _pendingTerminalTx;
  RoseContext? _ctx;
  bool _disposed = false;

  List<ProtocolFrameLog> get logs => List<ProtocolFrameLog>.from(_logs);

  void attach(RoseContext ctx) {
    _ctx = ctx;
  }

  void onLocaleChanged() {
    _notify();
  }

  String tr(String key, String fallback) {
    final ctx = _ctx;
    if (ctx == null) return fallback;
    final val = ctx.host.i18n.tr(key);
    return (val.isEmpty || val == key) ? fallback : val;
  }

  void detach() {
    _ctx = null;
    _pendingTerminalTx = null;
    _logs.clear();
  }

  void recordWireIn(String frame) {
    if (frame.isEmpty) return;
    final isEcho = frame.length > 1 && frame.startsWith('a');
    final text = isEcho ? _unescapeBasicHtml(frame.substring(1)) : frame;
    _append(
      direction: 'rx',
      rawFrame: frame,
      displayText: text,
      isEcho: isEcho,
    );
  }

  void recordWireOut(String frame) {
    if (frame.isEmpty) return;
    final fromTerminal = _pendingTerminalTx == frame;
    if (fromTerminal) _pendingTerminalTx = null;
    _append(
      direction: 'tx',
      rawFrame: frame,
      displayText: frame,
      isEcho: fromTerminal,
    );
  }

  /// 经宿主 `WireHost.send` 发送一条原始指令帧（登录帧 `*` 永远拒绝）。
  bool sendCommand(String raw) {
    final ctx = _ctx;
    final trimmed = raw.trim();
    if (ctx == null || trimmed.isEmpty) return false;
    if (trimmed.startsWith('*')) {
      ctx.host.ui.toast(
        tr('ext.terminal.login_blocked', '安全限制：不允许通过协议终端发送登录帧'),
      );
      return false;
    }
    _pendingTerminalTx = trimmed;
    try {
      ctx.host.wire.send(trimmed);
      // 若当前未连接（wireOut 未触发），仍将本次尝试记入发送日志便于排障。
      if (_pendingTerminalTx == trimmed) {
        _pendingTerminalTx = null;
        _append(
          direction: 'tx',
          rawFrame: trimmed,
          displayText: trimmed,
          isEcho: true,
        );
      }
      return true;
    } catch (e) {
      final errText = e.toString();
      _pendingTerminalTx = null;
      ctx.host.ui.toast('${tr('ext.terminal.send_failed', '发送失败')}：$errText');
      return false;
    }
  }

  void clearLogs() {
    if (_logs.isEmpty) return;
    _logs.clear();
    _notify();
  }

  void _append({
    required String direction,
    required String rawFrame,
    required String displayText,
    required bool isEcho,
  }) {
    _logs.add(
      ProtocolFrameLog(
        timestamp: DateTime.now(),
        direction: direction,
        rawFrame: rawFrame,
        displayText: displayText,
        isEcho: isEcho,
      ),
    );
    if (_logs.length > maxEntries) {
      _logs.removeRange(0, _logs.length - maxEntries);
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    detach();
    super.dispose();
  }

  static String _unescapeBasicHtml(String input) {
    return input
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&amp;', '&');
  }
}

/// 独立第三方扩展：协议终端（`iirose.protocol-terminal`）。
class ProtocolTerminalPlugin implements RosePlugin {
  @override
  PluginManifest get manifest => const PluginManifest(
        id: 'devtools.protocol-terminal',
        name: '协议终端',
        version: '1.0.0',
        api: '^1.0.0',
      );

  @override
  void activate(RoseContext ctx) {
    final store = ProtocolTerminalStore()..attach(ctx);

    ctx.listen(ctx.host.i18n.changes, (String _) {
      store.onLocaleChanged();
    });

    ctx.slots.add(
      Slots.locales,
      const LocalePackContribution(
        localeCode: 'zh_CN',
        strings: <String, String>{
          'ext.terminal.heading': '协议指令终端',
          'ext.terminal.echo_only': '只看指令回显',
          'ext.terminal.clear': '清空日志',
          'ext.terminal.hint': '原生协议帧',
          'ext.terminal.send': '发送',
          'ext.terminal.login_blocked': '安全限制：不允许通过协议终端发送登录帧',
          'ext.terminal.send_failed': '发送失败',
          '高级 · 协议终端': '高级 · 协议终端',
          '原生协议帧发送器': '原生协议帧发送器',
        },
      ),
    );
    ctx.slots.add(
      Slots.locales,
      const LocalePackContribution(
        localeCode: 'zh_TW',
        strings: <String, String>{
          'ext.terminal.heading': '協定指令終端',
          'ext.terminal.echo_only': '僅看指令回顯',
          'ext.terminal.clear': '清空日誌',
          'ext.terminal.hint': '原生協定幀',
          'ext.terminal.send': '傳送',
          'ext.terminal.login_blocked': '安全限制：不允許透過協定終端傳送登入幀',
          'ext.terminal.send_failed': '傳送失敗',
          '高级 · 协议终端': '進階 · 協定終端',
          '原生协议帧发送器': '原生協定幀傳送器',
        },
      ),
    );
    ctx.slots.add(
      Slots.locales,
      const LocalePackContribution(
        localeCode: 'en_US',
        strings: <String, String>{
          'ext.terminal.heading': 'Protocol Command Terminal',
          'ext.terminal.echo_only': 'Echo Only',
          'ext.terminal.clear': 'Clear Logs',
          'ext.terminal.hint': 'Raw protocol frame',
          'ext.terminal.send': 'Send',
          'ext.terminal.login_blocked':
              'Security restriction: login frames cannot be sent via Protocol Terminal',
          'ext.terminal.send_failed': 'Send failed',
          '高级 · 协议终端': 'Advanced · Protocol Terminal',
          '原生协议帧发送器': 'Raw protocol frame sender',
        },
      ),
    );

    ctx.pipelines.wireIn(const <String>[''], (String frame) {
      store.recordWireIn(frame);
      return frame;
    });

    ctx.pipelines.wireOut(const <String>[''], (String frame) {
      store.recordWireOut(frame);
      return frame;
    });

    ctx.slots.add(
      Slots.settingsPages,
      SettingsPageContribution(
        id: 'terminal',
        title: '高级 · 协议终端',
        subtitle: '原生协议帧发送器',
        icon: RoseIcons.terminal,
        builder: (BuildContext context, {required bool isMobile}) =>
            _ProtocolTerminalView(store: store),
      ),
    );

    ctx.own(
      Disposable.from(() {
        store.dispose();
      }),
    );
  }
}

class _ProtocolTerminalView extends StatefulWidget {
  const _ProtocolTerminalView({
    required this.store,
  });

  final ProtocolTerminalStore store;

  @override
  State<_ProtocolTerminalView> createState() => _ProtocolTerminalViewState();
}

class _ProtocolTerminalViewState extends State<_ProtocolTerminalView> {
  final TextEditingController _inputCtrl = TextEditingController();
  bool _echoOnly = true;

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    final ok = widget.store.sendCommand(text);
    if (ok && mounted) {
      _inputCtrl.clear();
    }
  }

  static String _formatHms(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final colors = RoseTheme.colorsOf(context);

    return ListenableBuilder(
      listenable: widget.store,
      builder: (BuildContext context, Widget? _) {
        final allLogs = widget.store.logs;
        final visibleLogs = <ProtocolFrameLog>[];
        for (var i = allLogs.length - 1; i >= 0; i--) {
          final entry = allLogs[i];
          if (!_echoOnly || entry.isEcho) {
            visibleLogs.add(entry);
          }
        }

        final lines = <String>[];
        for (var i = 0; i < visibleLogs.length; i++) {
          final e = visibleLogs[i];
          final dir = e.direction == 'tx' ? 'TX >' : 'RX <';
          final body = _echoOnly ? e.displayText : e.rawFrame;
          lines.add('[${_formatHms(e.timestamp)}] $dir $body');
        }

        return DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        widget.store.tr('ext.terminal.heading', '协议指令终端'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                    FilterChip(
                      label: Text(
                        widget.store.tr('ext.terminal.echo_only', '只看指令回显'),
                      ),
                      selected: _echoOnly,
                      onSelected: (bool v) {
                        setState(() {
                          _echoOnly = v;
                        });
                      },
                    ),
                    if (allLogs.isNotEmpty) ...<Widget>[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: widget.store.clearLogs,
                        child: Text(
                          widget.store.tr('ext.terminal.clear', '清空日志'),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                RoseInlineActionField(
                  controller: _inputCtrl,
                  hintText: widget.store.tr('ext.terminal.hint', '原生协议帧'),
                  actionLabel: widget.store.tr('ext.terminal.send', '发送'),
                  onAction: _submit,
                ),
                if (lines.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          lines.join('\n'),
                          style: TextStyle(
                            fontSize: 12,
                            fontFamily: 'monospace',
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
