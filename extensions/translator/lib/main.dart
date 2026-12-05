import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:rose_ext/rose_ext.dart';
import 'package:rose_ext/ui.dart';

/// 第三方扩展入口。
RosePlugin createPlugin() => TranslatorPlugin();

/// 翻译扩展状态与 LRU 缓存控制器（基于 `ChangeNotifier` 驱动界面刷新）。
class TranslatorStore extends ChangeNotifier {
  TranslatorStore({this.maxCacheEntries = 2000});

  static const String _cacheStorageKey = 'lru_cache_v1';
  static final Uri _iiroseTranslateUri =
      Uri.parse('https://a.iirose.com/lib/php/api/translate.php');
  static const String _myMemoryBase = 'https://api.mymemory.translated.net/get';

  final int maxCacheEntries;
  final Map<String, String> _messageTranslations = <String, String>{};
  final List<String> _cacheOrder = <String>[];
  final Map<String, String> _cacheMap = <String, String>{};
  RoseContext? _ctx;
  bool _disposed = false;

  void attach(RoseContext ctx) {
    _ctx = ctx;
    _loadCacheFromStorage(ctx.host.storage);
  }

  /// Rebuilds the UI after a host value it shows changed (locale, privacy).
  void onHostChanged() {
    _notify();
  }

  void detach() {
    _ctx = null;
    _messageTranslations.clear();
    _cacheOrder.clear();
    _cacheMap.clear();
    _notify();
  }

  String tr(String key, String fallback) {
    final ctx = _ctx;
    if (ctx == null) return fallback;
    final val = ctx.host.i18n.tr(key);
    return (val.isEmpty || val == key) ? fallback : val;
  }

  String? translationForMessage(String id) {
    if (!_messageTranslations.containsKey(id)) return null;
    return _messageTranslations[id];
  }

  Future<String?> translateMessage(
    RoseMessageRef msg, {
    String toLang = 'zh',
  }) async {
    final clean = msg.text.trim();
    if (clean.isEmpty) return null;
    final result = await translateText(clean, toLang: toLang);
    if (result != null && result.isNotEmpty) {
      _messageTranslations[msg.id] = result;
      _notify();
      return result;
    }
    _ctx?.host.ui.toast(tr('ext.translator.unavailable', '翻译服务暂时不可用'));
    return null;
  }

  /// Whether the user allows sending text to the public MyMemory service when
  /// the IIROSE endpoint fails.
  ///
  /// The choice belongs to the host's privacy settings, so it is read on every
  /// request instead of being cached. A revoked host reads as not allowed.
  bool get publicFallbackAllowed {
    final ctx = _ctx;
    if (ctx == null) return false;
    try {
      return ctx.host.privacy.allowPublicTranslationFallback;
    } catch (_) {
      return false;
    }
  }

  Future<String?> translateText(
    String text, {
    String toLang = 'zh',
    String? sourceLang,
  }) async {
    final ctx = _ctx;
    final clean = text.trim();
    if (ctx == null || clean.isEmpty) return null;

    final cacheKey = '${sourceLang ?? 'auto'}->$toLang:$clean';
    final cached = _readCache(cacheKey);
    if (cached != null) return cached;

    String? result;

    // 1. 优先尝试蔷薇翻译接口
    try {
      final resp = await ctx.host.net.post(
        _iiroseTranslateUri,
        headers: const <String, String>{
          'content-type': 'application/x-www-form-urlencoded',
        },
        body: <String, String>{
          'to': toLang,
          'text': clean,
        },
      );
      final body = resp.text.trim();
      if (resp.status == 200 && body.isNotEmpty) {
        final decoded = jsonDecode(body);
        if (decoded is Map) {
          final responseObj = decoded['Response'];
          if (responseObj is Map) {
            final target = responseObj['TargetText'];
            if (target != null && target.toString().trim().isNotEmpty) {
              result = target.toString().trim();
            }
          }
        }
      }
    } catch (_) {}

    // 2. 宿主隐私设置允许时才降级到 MyMemory 公共接口：它会把原文交给第三方。
    if (result == null && publicFallbackAllowed) {
      try {
        final hasCjk = _containsCjk(clean);
        final from = sourceLang ?? (hasCjk ? 'zh-CN' : 'en');
        final to = toLang == 'zh'
            ? (from.startsWith('zh') ? 'en' : 'zh-CN')
            : toLang;
        final uri = Uri.parse(_myMemoryBase).replace(
          queryParameters: <String, String>{
            'q': clean,
            'langpair': '$from|$to',
          },
        );
        final resp = await ctx.host.net.get(uri);
        final body = resp.text.trim();
        if (resp.status == 200 && body.isNotEmpty) {
          final decoded = jsonDecode(body);
          if (decoded is Map) {
            final responseData = decoded['responseData'];
            if (responseData is Map) {
              final translated = responseData['translatedText'];
              if (translated != null &&
                  translated.toString().trim().isNotEmpty) {
                result = translated.toString().trim();
              }
            }
          }
        }
      } catch (_) {}
    }

    if (result != null && result.isNotEmpty) {
      await _writeCache(ctx.host.storage, cacheKey, result);
      return result;
    }
    return null;
  }

  Future<bool> sendResultToPublic(String text) async {
    final ctx = _ctx;
    final clean = text.trim();
    if (ctx == null || clean.isEmpty) return false;
    try {
      await ctx.host.message.sendPublic(clean);
      ctx.host.ui.toast(tr('ext.translator.sent', '已发送译文至当前房间'));
      return true;
    } catch (e) {
      final errText = e.toString();
      ctx.host.ui.toast('${tr('ext.translator.send_failed', '发送失败')}：$errText');
      return false;
    }
  }

  Future<void> copyResult(String text) async {
    final ctx = _ctx;
    final clean = text.trim();
    if (ctx == null || clean.isEmpty) return;
    try {
      await ctx.host.ui.copyText(clean);
      ctx.host.ui.toast(tr('ext.translator.copied', '已复制译文'));
    } catch (e) {
      ctx.host.ui.toast(e.toString());
    }
  }

  static bool _containsCjk(String s) {
    for (var i = 0; i < s.length; i++) {
      final code = s.codeUnitAt(i);
      if (code >= 0x4E00 && code <= 0x9FFF) return true;
    }
    return false;
  }

  void _loadCacheFromStorage(StorageHost storage) {
    _cacheOrder.clear();
    _cacheMap.clear();
    final raw = storage.get<Object?>(_cacheStorageKey);
    if (raw is Map) {
      raw.forEach((Object? k, Object? v) {
        final ks = k?.toString() ?? '';
        final vs = v?.toString() ?? '';
        if (ks.isNotEmpty && vs.isNotEmpty) {
          _cacheOrder.remove(ks);
          _cacheOrder.add(ks);
          _cacheMap[ks] = vs;
        }
      });
      _trimCache();
    }
  }

  String? _readCache(String key) {
    if (!_cacheMap.containsKey(key)) return null;
    final val = _cacheMap[key];
    if (val == null) return null;
    _cacheOrder.remove(key);
    _cacheOrder.add(key);
    return val;
  }

  Future<void> _writeCache(
    StorageHost storage,
    String key,
    String value,
  ) async {
    _cacheOrder.remove(key);
    _cacheOrder.add(key);
    _cacheMap[key] = value;
    _trimCache();
    try {
      final out = <String, String>{};
      for (var i = 0; i < _cacheOrder.length; i++) {
        final k = _cacheOrder[i];
        final v = _cacheMap[k];
        if (v != null) {
          out[k] = v;
        }
      }
      await storage.set(_cacheStorageKey, out);
    } catch (_) {}
  }

  void _trimCache() {
    while (_cacheOrder.length > maxCacheEntries) {
      final oldest = _cacheOrder.removeAt(0);
      _cacheMap.remove(oldest);
    }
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
}

/// 独立第三方扩展：翻译（`imw.translator`）。
class TranslatorPlugin implements RosePlugin {
  @override
  PluginManifest get manifest => const PluginManifest(
        id: 'imw.translator',
        name: '翻译',
        version: '1.1.0',
        api: '^1.1.0',
      );

  @override
  void activate(RoseContext ctx) {
    final store = TranslatorStore()..attach(ctx);

    ctx.listen(ctx.host.i18n.changes, (String _) {
      store.onHostChanged();
    });
    // 公共翻译回退由宿主“设置 · 隐私”统一决定；变化时刷新工具页上的说明。
    ctx.listen(
      ctx.host.privacy.allowPublicTranslationFallbackChanges,
      (bool _) {
        store.onHostChanged();
      },
    );

    // 贡献三语词条，便于随宿主语言切换自动同步翻译扩展自身文案。
    ctx.slots.add(
      Slots.locales,
      const LocalePackContribution(
        localeCode: 'zh_CN',
        strings: <String, String>{
          'ext.translator.title': '翻译',
          'ext.translator.input_label': '待翻译文本',
          'ext.translator.run': '翻译',
          'ext.translator.copy': '复制',
          'ext.translator.send_public': '发往公聊',
          'ext.translator.copied': '已复制译文',
          'ext.translator.sent': '已发送译文至当前房间',
          'ext.translator.send_failed': '发送失败',
          'ext.translator.unavailable': '翻译服务暂时不可用，请稍后重试',
          'ext.translator.to_zh': '译为中文',
          'ext.translator.to_en': '译为英文',
          'ext.translator.to_ja': '译为日文',
          'ext.translator.to_ko': '译为韩文',
          'ext.translator.public_fallback_on':
              '蔷薇翻译不可用时会把文本发送给第三方服务 MyMemory，可在“设置 · 隐私”中关闭',
          'ext.translator.public_fallback_off':
              '蔷薇翻译不可用时不会改用第三方翻译服务，可在“设置 · 隐私”中开启',
          '中 / 英 / 日 / 韩': '中 / 英 / 日 / 韩',
        },
      ),
    );
    ctx.slots.add(
      Slots.locales,
      const LocalePackContribution(
        localeCode: 'zh_TW',
        strings: <String, String>{
          'ext.translator.title': '翻譯',
          'ext.translator.input_label': '待翻譯文字',
          'ext.translator.run': '翻譯',
          'ext.translator.copy': '複製',
          'ext.translator.send_public': '發往公聊',
          'ext.translator.copied': '已複製譯文',
          'ext.translator.sent': '已傳送譯文至目前房間',
          'ext.translator.send_failed': '傳送失敗',
          'ext.translator.unavailable': '翻譯服務暫時無法使用，請稍後再試',
          'ext.translator.to_zh': '譯為中文',
          'ext.translator.to_en': '譯為英文',
          'ext.translator.to_ja': '譯為日文',
          'ext.translator.to_ko': '譯為韓文',
          'ext.translator.public_fallback_on':
              '薔薇翻譯無法使用時會把文字傳送給第三方服務 MyMemory，可在「設定 · 隱私」中關閉',
          'ext.translator.public_fallback_off':
              '薔薇翻譯無法使用時不會改用第三方翻譯服務，可在「設定 · 隱私」中開啟',
          '翻译': '翻譯',
          '中 / 英 / 日 / 韩': '中 / 英 / 日 / 韓',
        },
      ),
    );
    ctx.slots.add(
      Slots.locales,
      const LocalePackContribution(
        localeCode: 'en_US',
        strings: <String, String>{
          'ext.translator.title': 'Translator',
          'ext.translator.input_label': 'Text to translate',
          'ext.translator.run': 'Translate',
          'ext.translator.copy': 'Copy',
          'ext.translator.send_public': 'Send to Room',
          'ext.translator.copied': 'Translation copied',
          'ext.translator.sent': 'Translation sent to room',
          'ext.translator.send_failed': 'Send failed',
          'ext.translator.unavailable':
              'Translation service temporarily unavailable',
          'ext.translator.to_zh': 'Chinese',
          'ext.translator.to_en': 'English',
          'ext.translator.to_ja': 'Japanese',
          'ext.translator.to_ko': 'Korean',
          'ext.translator.public_fallback_on':
              'When IIROSE translation is unavailable, the text is sent to the '
              'third-party MyMemory service. Change this in Settings · Privacy.',
          'ext.translator.public_fallback_off':
              'When IIROSE translation is unavailable, no third-party service '
              'is used. Change this in Settings · Privacy.',
          '翻译': 'Translate',
          '中 / 英 / 日 / 韩': 'ZH / EN / JA / KO',
        },
      ),
    );

    ctx.slots.add(
      Slots.messageActions,
      MessageActionContribution(
        id: 'translate',
        label: '翻译',
        icon: RoseIcons.translate,
        when: (RoseMessageRef m) => m.text.trim().isNotEmpty,
        run: (RoseCommandContext c, RoseMessageRef m) =>
            store.translateMessage(m),
      ),
    );

    ctx.slots.add(
      Slots.messageBody,
      MessageBodyContribution(
        id: 'translated_text',
        build: (BuildContext context, RoseMessageRef ref, Widget child) =>
            _TranslatedMessageWrapper(
          messageId: ref.id,
          isSelf: ref.isSelf,
          store: store,
          child: child,
        ),
      ),
    );

    ctx.slots.add(
      Slots.settingsPages,
      SettingsPageContribution(
        id: 'translator',
        title: '翻译',
        subtitle: '中 / 英 / 日 / 韩',
        icon: RoseIcons.translate,
        builder: (BuildContext context, {required bool isMobile}) =>
            _TranslatorToolView(store: store),
      ),
    );

    ctx.own(
      Disposable.from(() {
        store.dispose();
      }),
    );
  }
}

class _TranslatedMessageWrapper extends StatelessWidget {
  const _TranslatedMessageWrapper({
    required this.messageId,
    required this.isSelf,
    required this.store,
    required this.child,
  });

  final String messageId;
  final bool isSelf;
  final TranslatorStore store;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = RoseTheme.colorsOf(context);
    return ListenableBuilder(
      listenable: store,
      builder: (BuildContext context, Widget? _) {
        final translated = store.translationForMessage(messageId);
        if (translated == null || translated.isEmpty) {
          return child;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            child,
            const SizedBox(height: 6),
            DecoratedBox(
              decoration: BoxDecoration(
                color: isSelf
                    ? colors.surfaceContainerHighest
                    : colors.secondaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      RoseIcons.translate,
                      size: 14,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        translated,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TranslatorToolView extends StatefulWidget {
  const _TranslatorToolView({required this.store});

  final TranslatorStore store;

  @override
  State<_TranslatorToolView> createState() => _TranslatorToolViewState();
}

class _TranslatorToolViewState extends State<_TranslatorToolView> {
  final TextEditingController _inputCtrl = TextEditingController();
  String _target = 'zh';
  String? _result;
  bool _busy = false;

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  Future<void> _runTranslate() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() {
      _busy = true;
    });
    final res = await widget.store.translateText(text, toLang: _target);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = res ??
          widget.store.tr('ext.translator.unavailable', '翻译服务暂时不可用，请稍后重试');
    });
  }

  Widget _langChip(String code, String labelKey, String fallback) {
    return FilterChip(
      label: Text(widget.store.tr(labelKey, fallback)),
      selected: _target == code,
      onSelected: (bool _) {
        setState(() {
          _target = code;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = RoseTheme.colorsOf(context);
    final s = widget.store;

    return ListenableBuilder(
      listenable: s,
      builder: (BuildContext context, Widget? _) {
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
                Text(
                  s.tr('ext.translator.title', '翻译'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _langChip('zh', 'ext.translator.to_zh', '译为中文'),
                    _langChip('en', 'ext.translator.to_en', '译为英文'),
                    _langChip('ja', 'ext.translator.to_ja', '译为日文'),
                    _langChip('ko', 'ext.translator.to_ko', '译为韩文'),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  s.tr('ext.translator.input_label', '待翻译文本'),
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: TextField(
                      controller: _inputCtrl,
                      minLines: 3,
                      maxLines: 6,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  s.publicFallbackAllowed
                      ? s.tr(
                          'ext.translator.public_fallback_on',
                          '蔷薇翻译不可用时会把文本发送给第三方服务 MyMemory，可在“设置 · 隐私”中关闭',
                        )
                      : s.tr(
                          'ext.translator.public_fallback_off',
                          '蔷薇翻译不可用时不会改用第三方翻译服务，可在“设置 · 隐私”中开启',
                        ),
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: _busy ? null : _runTranslate,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (_busy)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          const Icon(RoseIcons.translate, size: 16),
                        const SizedBox(width: 6),
                        Text(s.tr('ext.translator.run', '翻译')),
                      ],
                    ),
                  ),
                ),
                if (_result != null) ...<Widget>[
                  const SizedBox(height: 12),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            _result!,
                            style: TextStyle(
                              fontSize: 14,
                              color: colors.onSecondaryContainer,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: <Widget>[
                              TextButton(
                                onPressed: () => s.copyResult(_result!),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const Icon(RoseIcons.copy, size: 15),
                                    const SizedBox(width: 4),
                                    Text(s.tr('ext.translator.copy', '复制')),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              TextButton(
                                onPressed: () => s.sendResultToPublic(_result!),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const Icon(RoseIcons.send, size: 15),
                                    const SizedBox(width: 4),
                                    Text(
                                      s.tr('ext.translator.send_public', '发往公聊'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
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
