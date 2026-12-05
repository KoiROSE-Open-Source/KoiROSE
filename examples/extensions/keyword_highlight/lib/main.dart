import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rose_ext/rose_ext.dart';
import 'package:rose_ext/ui.dart';

/// 扩展包入口：宿主在加载字节码时会查找并调用这个顶层函数。
RosePlugin createPlugin() => KeywordHighlightPlugin();

/// 示例扩展：关键词高亮。
///
/// 示范第三方扩展可用到的每一类能力：
/// 1. 事件管线（订阅公聊/私聊消息事件做匹配与提醒）；
/// 2. 界面位置（包裹命中的消息气泡、命令面板命令、消息右键/长按操作、桌面快捷键）；
/// 3. 宿主门面（私有存储、吐司提示、系统通知、自动回复公聊消息）；
/// 4. 声明式设置（监听用户修改并立即生效）。
class KeywordHighlightPlugin implements RosePlugin {
  @override
  PluginManifest get manifest => const PluginManifest(
        id: 'example.highlight',
        name: '关键词高亮',
        version: '0.5.0',
        api: '^1.0.0',
      );

  List<String> _keywords = <String>[];
  String _scope = 'all';
  int? _colorArgb;
  bool _boldSender = true;
  bool _soundEnabled = false;
  bool _notifyEnabled = false;
  bool _paused = false;

  String _tr(
    RoseContext ctx,
    String key,
    String fallback, [
    Map<String, String>? params,
  ]) {
    final val = ctx.host.i18n.tr(key, params);
    if (val.isNotEmpty && val != key) return val;
    var out = fallback;
    if (params != null) {
      params.forEach((String k, String v) {
        out = out.replaceAll('{$k}', v);
      });
    }
    return out;
  }

  @override
  void activate(RoseContext ctx) {
    // 0. 注册三语词条包，支持中/繁/英即时切换。
    ctx.slots.add(
      Slots.locales,
      const LocalePackContribution(
        localeCode: 'zh_CN',
        strings: <String, String>{
          'ext.highlight.some_user': '某位用户',
          'ext.highlight.notify_title': '命中关键词：{word}',
          'ext.highlight.paused': '已暂停关键词高亮',
          'ext.highlight.resumed': '已恢复关键词高亮',
          'ext.highlight.no_word': '消息里没有可添加的词语',
          'ext.highlight.exists': '关键词已存在：{word}',
          'ext.highlight.limit': '最多只能添加 50 个关键词',
          'ext.highlight.added': '已添加关键词：{word}',
          'ext.highlight.modal_title': '添加关键词',
          'ext.highlight.modal_hint': '输入要高亮的关键词',
          'ext.highlight.modal_action': '添加',
          '把选中的词加入关键词': '把选中的词加入关键词',
          '将新的词语加入关键词高亮列表': '将新的词语加入关键词高亮列表',
          '暂停或恢复关键词高亮': '暂停或恢复关键词高亮',
          '暂停或恢复高亮': '暂停或恢复高亮',
        },
      ),
    );
    ctx.slots.add(
      Slots.locales,
      const LocalePackContribution(
        localeCode: 'zh_TW',
        strings: <String, String>{
          'ext.highlight.some_user': '某位使用者',
          'ext.highlight.notify_title': '命中關鍵詞：{word}',
          'ext.highlight.paused': '已暫停關鍵詞高亮',
          'ext.highlight.resumed': '已恢復關鍵詞高亮',
          'ext.highlight.no_word': '訊息裡沒有可新增的詞彙',
          'ext.highlight.exists': '關鍵詞已存在：{word}',
          'ext.highlight.limit': '最多只能新增 50 個關鍵詞',
          'ext.highlight.added': '已新增關鍵詞：{word}',
          'ext.highlight.modal_title': '新增關鍵詞',
          'ext.highlight.modal_hint': '輸入要高亮的關鍵詞',
          'ext.highlight.modal_action': '新增',
          '把选中的词加入关键词': '把選中的詞加入關鍵詞',
          '将新的词语加入关键词高亮列表': '將新的詞彙加入關鍵詞高亮清單',
          '暂停或恢复关键词高亮': '暫停或恢復關鍵詞高亮',
          '暂停或恢复高亮': '暫停或恢復高亮',
        },
      ),
    );
    ctx.slots.add(
      Slots.locales,
      const LocalePackContribution(
        localeCode: 'en_US',
        strings: <String, String>{
          'ext.highlight.some_user': 'Someone',
          'ext.highlight.notify_title': 'Keyword matched: {word}',
          'ext.highlight.paused': 'Keyword highlight paused',
          'ext.highlight.resumed': 'Keyword highlight resumed',
          'ext.highlight.no_word': 'No word found to add in this message',
          'ext.highlight.exists': 'Keyword already exists: {word}',
          'ext.highlight.limit': 'You can add up to 50 keywords',
          'ext.highlight.added': 'Added keyword: {word}',
          'ext.highlight.modal_title': 'Add Keyword',
          'ext.highlight.modal_hint': 'Enter keyword to highlight',
          'ext.highlight.modal_action': 'Add',
          '把选中的词加入关键词': 'Add Selected Word to Keywords',
          '将新的词语加入关键词高亮列表': 'Add a new word to the highlight list',
          '暂停或恢复关键词高亮': 'Pause or resume keyword highlighting',
          '暂停或恢复高亮': 'Toggle Keyword Highlight',
        },
      ),
    );

    // 1. 启动时从声明式设置与私有存储恢复状态。
    _reloadSettings(ctx.settings);
    _paused = ctx.host.storage.get('paused') == true;

    // 监听设置变化，让用户在“扩展设置”里的改动立即生效。
    ctx.listen(ctx.settings.changes, (String _) {
      _reloadSettings(ctx.settings);
    });

    // 2. 订阅事件管线：监听公聊与私聊消息事件。
    //    注意：同步处理器里不做重计算，只匹配关键词并记录统计或触发异步提醒。
    ctx.pipelines.event(
      <String>[
        RoseEventTypes.messagePublic,
        RoseEventTypes.messagePrivate,
      ],
      (RoseEvent event) {
        if (_paused || _keywords.isEmpty) return event;
        if (_scope == 'room' && event.type == RoseEventTypes.messagePrivate) {
          return event;
        }

        final data = event.data;
        final text = (data['text'] ?? '').toString();
        final matched = _findMatchedKeyword(text);
        if (matched == null) return event;

        final isSelf = data['isSelf'] == true;
        final senderName = (data['senderName'] ??
                _tr(ctx, 'ext.highlight.some_user', '某位用户'))
            .toString();

        // 记录命中次数到扩展私有存储（host.storage）。
        final prevCount = ctx.host.storage.get('hitCount');
        final nextCount = (prevCount is int ? prevCount : 0) + 1;
        ctx.host.storage.set('hitCount', nextCount);
        ctx.host.storage.set('lastMatchedKeyword', matched);

        ctx.log('命中关键词「$matched」($senderName)');

        // 若开启了“命中时发送系统通知”，调用 host.ui.notify（受宿主限流保护）。
        if (_notifyEnabled && !isSelf) {
          ctx.host.ui.notify(
            title: _tr(
              ctx,
              'ext.highlight.notify_title',
              '命中关键词：{word}',
              <String, String>{'word': matched},
            ),
            body: '$senderName：$text',
          );
        }

        // 若在私有存储里启用了自动回复（默认关闭），通过 host.message.sendPublic 回复。
        final autoReplyEnabled =
            ctx.host.storage.get('autoReplyEnabled') == true;
        final autoReplyText =
            (ctx.host.storage.get('autoReplyText') ?? '').toString().trim();
        if (autoReplyEnabled &&
            !isSelf &&
            event.type == RoseEventTypes.messagePublic &&
            autoReplyText.isNotEmpty) {
          ctx.host.message.sendPublic(autoReplyText);
        }

        if (_soundEnabled && !isSelf) {
          ctx.log('已按提示音偏好记录命中事件');
        }

        // 返回原事件，不吞掉消息。
        return event;
      },
    );

    // 3. 界面位置：Slots.messageBody —— 为命中的消息气泡加底色。
    ctx.slots.add(
      Slots.messageBody,
      MessageBodyContribution(
        id: 'highlight',
        build: (BuildContext context, RoseMessageRef msg, Widget child) {
          if (_paused || _keywords.isEmpty) return child;
          if (_scope == 'room' && msg.target == MessageTarget.private) {
            return child;
          }
          if (_findMatchedKeyword(msg.text) == null) return child;

          // 读取宿主主题语义色，或使用用户在设置中自选的高亮底色。
          final colors = RoseTheme.colorsOf(context);
          final Color tint = _colorArgb == null
              ? colors.primaryContainer
              : Color((_colorArgb! & 0x00FFFFFF) | 0x38000000);

          final Widget content = _boldSender
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      msg.senderName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    child,
                  ],
                )
              : child;

          return DecoratedBox(
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: content,
            ),
          );
        },
      ),
    );

    // 4. 界面位置：Slots.paletteCommands —— 命令面板两条命令。
    ctx.slots.add(
      Slots.paletteCommands,
      RoseCommand(
        id: 'highlight.add',
        title: '添加关键词',
        subtitle: '将新的词语加入关键词高亮列表',
        icon: RoseIcons.add,
        run: (RoseCommandContext c) async {
          await _showAddKeywordModal(ctx, c.context);
        },
      ),
    );

    ctx.slots.add(
      Slots.paletteCommands,
      RoseCommand(
        id: 'highlight.toggle',
        title: '暂停高亮',
        subtitle: '暂停或恢复关键词高亮',
        icon: RoseIcons.highlight,
        run: (RoseCommandContext c) async {
          _paused = !_paused;
          await ctx.host.storage.set('paused', _paused);
          ctx.host.ui.toast(
            _paused
                ? _tr(ctx, 'ext.highlight.paused', '已暂停关键词高亮')
                : _tr(ctx, 'ext.highlight.resumed', '已恢复关键词高亮'),
          );
        },
      ),
    );

    // 5. 界面位置：Slots.messageActions —— 消息菜单“把选中的词加入关键词”。
    ctx.slots.add(
      Slots.messageActions,
      MessageActionContribution(
        id: 'add_word',
        label: '把选中的词加入关键词',
        icon: RoseIcons.highlight,
        when: (RoseMessageRef msg) => msg.text.trim().isNotEmpty,
        run: (RoseCommandContext c, RoseMessageRef msg) async {
          final word = _extractCandidateWord(msg.text);
          if (word.isEmpty) {
            ctx.host.ui.toast(
              _tr(ctx, 'ext.highlight.no_word', '消息里没有可添加的词语'),
            );
            return;
          }
          await _appendKeyword(ctx, word);
        },
      ),
    );

    // 6. 界面位置：Slots.shortcuts —— 桌面全局快捷键（Ctrl + Shift + H）。
    ctx.slots.add(
      Slots.shortcuts,
      ShortcutContribution(
        id: 'toggle',
        label: '暂停或恢复高亮',
        commandId: 'highlight.toggle',
        defaultActivator: SingleActivator(
          LogicalKeyboardKey.keyH,
          control: true,
          shift: true,
        ),
      ),
    );
  }

  void _reloadSettings(RoseSettings settings) {
    final rawKeywords = settings.get('keywords');
    final parsed = <String>[];
    if (rawKeywords is List) {
      for (var i = 0; i < rawKeywords.length; i++) {
        final item = rawKeywords[i].toString().trim();
        if (item.isNotEmpty) {
          parsed.add(item);
        }
      }
    }
    _keywords = parsed;

    final rawScope = settings.get('scope');
    _scope = rawScope is String && rawScope.isNotEmpty ? rawScope : 'all';

    final rawColor = settings.get('color');
    _colorArgb = _parseColorHex(rawColor);

    _boldSender = settings.get('boldSender') != false;
    _soundEnabled = settings.get('sound') == true;
    _notifyEnabled = settings.get('notify') == true;
  }

  int? _parseColorHex(Object? raw) {
    if (raw is int) return raw;
    if (raw is! String) return null;
    final cleaned = raw.trim().replaceFirst('#', '');
    if (cleaned.length == 6) {
      return int.tryParse('FF$cleaned', radix: 16);
    }
    if (cleaned.length == 8) {
      return int.tryParse(cleaned, radix: 16);
    }
    return null;
  }

  String? _findMatchedKeyword(String text) {
    if (text.isEmpty || _keywords.isEmpty) return null;
    final lower = text.toLowerCase();
    for (var i = 0; i < _keywords.length; i++) {
      final kw = _keywords[i];
      if (kw.isNotEmpty && lower.contains(kw.toLowerCase())) {
        return kw;
      }
    }
    return null;
  }

  String _extractCandidateWord(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return '';
    final parts = trimmed.split(' ');
    for (var i = 0; i < parts.length; i++) {
      final token = parts[i].trim();
      if (token.isNotEmpty) {
        return token.length > 16 ? token.substring(0, 16) : token;
      }
    }
    return trimmed.length > 16 ? trimmed.substring(0, 16) : trimmed;
  }

  Future<void> _appendKeyword(RoseContext ctx, String rawWord) async {
    final word = rawWord.trim();
    if (word.isEmpty) return;

    final current = List<String>.from(_keywords);
    for (var i = 0; i < current.length; i++) {
      if (current[i].toLowerCase() == word.toLowerCase()) {
        ctx.host.ui.toast(
          _tr(
            ctx,
            'ext.highlight.exists',
            '关键词已存在：{word}',
            <String, String>{'word': word},
          ),
        );
        return;
      }
    }
    if (current.length >= 50) {
      ctx.host.ui.toast(
        _tr(ctx, 'ext.highlight.limit', '最多只能添加 50 个关键词'),
      );
      return;
    }

    current.add(word);
    await ctx.settings.set('keywords', current);
    _keywords = current;
    ctx.host.ui.toast(
      _tr(
        ctx,
        'ext.highlight.added',
        '已添加关键词：{word}',
        <String, String>{'word': word},
      ),
    );
  }

  Future<void> _showAddKeywordModal(RoseContext ctx, BuildContext context) async {
    final controller = TextEditingController();
    await ctx.host.ui.showModal(
      context,
      title: _tr(ctx, 'ext.highlight.modal_title', '添加关键词'),
      maxDialogWidth: 420,
      builder: (BuildContext modalCtx) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: RoseInlineActionField(
            controller: controller,
            hintText: _tr(ctx, 'ext.highlight.modal_hint', '输入要高亮的关键词'),
            actionLabel: _tr(ctx, 'ext.highlight.modal_action', '添加'),
            onAction: () async {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              await _appendKeyword(ctx, text);
              Navigator.of(modalCtx).pop();
            },
          ),
        );
      },
    );
  }
}
