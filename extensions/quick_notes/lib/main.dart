import 'package:flutter/material.dart';
import 'package:rose_ext/rose_ext.dart';
import 'package:rose_ext/ui.dart';

/// 第三方扩展入口。
RosePlugin createPlugin() => QuickNotesPlugin();

/// 快捷便签条目。
class QuickNoteItem {
  const QuickNoteItem({
    required this.id,
    required this.title,
    required this.content,
    required this.updatedAtMs,
    this.pinned = false,
  });

  final String id;
  final String title;
  final String content;
  final int updatedAtMs;
  final bool pinned;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'title': title,
        'content': content,
        'updatedAt': updatedAtMs,
        'pinned': pinned,
      };

  static QuickNoteItem? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = (raw['id'] ?? '').toString().trim();
    final content = (raw['content'] ?? '').toString();
    final title = (raw['title'] ?? '').toString();
    if (id.isEmpty && content.trim().isEmpty && title.trim().isEmpty) {
      return null;
    }
    final tsRaw = raw['updatedAt'];
    final tsMs = tsRaw is int ? tsRaw : int.tryParse('$tsRaw') ?? 0;
    final firstLine = content.split('\n').first;
    return QuickNoteItem(
      id: id.isEmpty ? 'note_$tsMs' : id,
      title: title.isEmpty ? firstLine : title,
      content: content,
      updatedAtMs: tsMs > 0 ? tsMs : DateTime.now().millisecondsSinceEpoch,
      pinned: raw['pinned'] == true,
    );
  }
}

/// 快捷便签状态与持久化存储控制器。
class QuickNotesStore extends ChangeNotifier {
  static const String _storageKey = 'notes';

  final List<QuickNoteItem> _notes = <QuickNoteItem>[];
  RoseContext? _ctx;
  bool _disposed = false;

  List<QuickNoteItem> get notes => List<QuickNoteItem>.from(_notes);

  void attach(RoseContext ctx) {
    _ctx = ctx;
    _load(ctx.host.storage);
  }

  void onLocaleChanged() {
    _notify();
  }

  void detach() {
    _ctx = null;
  }

  String tr(String key, String fallback) {
    final ctx = _ctx;
    if (ctx == null) return fallback;
    final val = ctx.host.i18n.tr(key);
    return (val.isEmpty || val == key) ? fallback : val;
  }

  void _load(StorageHost storage) {
    _notes.clear();
    final stored = storage.get<Object?>(_storageKey);
    if (stored is List) {
      for (var i = 0; i < stored.length; i++) {
        final item = QuickNoteItem.fromJson(stored[i]);
        if (item != null) {
          _notes.add(item);
        }
      }
      _sortNotes();
    }
    _notify();
  }

  Future<void> upsertNote(QuickNoteItem note) async {
    var replaced = false;
    for (var i = 0; i < _notes.length; i++) {
      if (_notes[i].id == note.id) {
        _notes[i] = note;
        replaced = true;
        break;
      }
    }
    if (!replaced) {
      _notes.insert(0, note);
    }
    _sortNotes();
    final ctx = _ctx;
    if (ctx != null) {
      await _persist(ctx.host.storage);
    }
    _notify();
  }

  Future<void> deleteNote(String id) async {
    var removed = false;
    for (var i = _notes.length - 1; i >= 0; i--) {
      if (_notes[i].id == id) {
        _notes.removeAt(i);
        removed = true;
      }
    }
    if (!removed) return;
    final ctx = _ctx;
    if (ctx != null) {
      await _persist(ctx.host.storage);
    }
    _notify();
  }

  Future<void> _persist(StorageHost storage) async {
    final encoded = <Map<String, Object?>>[];
    for (var i = 0; i < _notes.length; i++) {
      encoded.add(_notes[i].toJson());
    }
    await storage.set(_storageKey, encoded);
  }

  void _sortNotes() {
    _notes.sort((QuickNoteItem a, QuickNoteItem b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updatedAtMs.compareTo(a.updatedAtMs);
    });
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

/// 独立第三方扩展：快捷便签（`imw.quick-notes`）。
class QuickNotesPlugin implements RosePlugin {
  @override
  PluginManifest get manifest => const PluginManifest(
        id: 'imw.quick-notes',
        name: '快捷便签',
        version: '1.0.0',
        api: '^1.0.0',
      );

  @override
  void activate(RoseContext ctx) {
    final store = QuickNotesStore()..attach(ctx);

    ctx.listen(ctx.host.i18n.changes, (String _) {
      store.onLocaleChanged();
    });

    ctx.slots.add(
      Slots.locales,
      const LocalePackContribution(
        localeCode: 'zh_CN',
        strings: <String, String>{
          'ext.notes.title': '随身便签',
          'ext.notes.new': '新建',
          'ext.notes.new_title': '新建便签',
          'ext.notes.field_title': '标题（可选）',
          'ext.notes.field_content': '内容',
          'ext.notes.empty': '暂无便签',
          'ext.notes.cancel': '取消',
          'ext.notes.save': '保存',
          'ext.notes.delete': '删除便签',
          '快捷便签': '快捷便签',
        },
      ),
    );
    ctx.slots.add(
      Slots.locales,
      const LocalePackContribution(
        localeCode: 'zh_TW',
        strings: <String, String>{
          'ext.notes.title': '隨身便籤',
          'ext.notes.new': '新增',
          'ext.notes.new_title': '新增便籤',
          'ext.notes.field_title': '標題（可選）',
          'ext.notes.field_content': '內容',
          'ext.notes.empty': '暫無便籤',
          'ext.notes.cancel': '取消',
          'ext.notes.save': '儲存',
          'ext.notes.delete': '刪除便籤',
          '快捷便签': '快捷便籤',
        },
      ),
    );
    ctx.slots.add(
      Slots.locales,
      const LocalePackContribution(
        localeCode: 'en_US',
        strings: <String, String>{
          'ext.notes.title': 'Quick Notes',
          'ext.notes.new': 'New',
          'ext.notes.new_title': 'New Note',
          'ext.notes.field_title': 'Title (optional)',
          'ext.notes.field_content': 'Content',
          'ext.notes.empty': 'No notes yet',
          'ext.notes.cancel': 'Cancel',
          'ext.notes.save': 'Save',
          'ext.notes.delete': 'Delete note',
          '快捷便签': 'Quick Notes',
        },
      ),
    );

    ctx.slots.add(
      Slots.composerTools,
      ComposerToolContribution(
        id: 'notes',
        label: '快捷便签',
        icon: RoseIcons.note,
        panelBuilder: (BuildContext context, ComposerHandle composer) =>
            _QuickNotesPanel(
          ctx: ctx,
          store: store,
          composer: composer,
        ),
      ),
    );

    ctx.own(
      Disposable.from(() {
        store.dispose();
      }),
    );
  }
}

class _QuickNotesPanel extends StatefulWidget {
  const _QuickNotesPanel({
    required this.ctx,
    required this.store,
    required this.composer,
  });

  final RoseContext ctx;
  final QuickNotesStore store;
  final ComposerHandle composer;

  @override
  State<_QuickNotesPanel> createState() => _QuickNotesPanelState();
}

class _QuickNotesPanelState extends State<_QuickNotesPanel> {
  Future<void> _openEditor(BuildContext context) async {
    final s = widget.store;
    await widget.ctx.host.ui.showModal<void>(
      context,
      title: s.tr('ext.notes.new_title', '新建便签'),
      maxDialogWidth: 420,
      builder: (BuildContext modalCtx) {
        return _QuickNoteEditorBody(
          store: s,
          onSaved: (String title, String content) async {
            final nowMs = DateTime.now().millisecondsSinceEpoch;
            final firstLine = content.split('\n').first;
            await s.upsertNote(
              QuickNoteItem(
                id: 'note_$nowMs',
                title: title.isEmpty ? firstLine : title,
                content: content,
                updatedAtMs: nowMs,
              ),
            );
          },
        );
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
        final notes = s.notes;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${s.tr('ext.notes.title', '随身便签')} (${notes.length})',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _openEditor(context),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(RoseIcons.add, size: 16),
                      const SizedBox(width: 4),
                      Text(s.tr('ext.notes.new', '新建')),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (notes.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  s.tr('ext.notes.empty', '暂无便签'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: notes.length,
                  separatorBuilder: (BuildContext _, int _) =>
                      const SizedBox(height: 6),
                  itemBuilder: (BuildContext context, int i) {
                    final note = notes[i];
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          widget.composer.insertAtCursor(note.content);
                          widget.composer.closeTools();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      note.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: colors.onSurface,
                                      ),
                                    ),
                                    if (note.content != note.title) ...<Widget>[
                                      const SizedBox(height: 2),
                                      Text(
                                        note.content,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: s.tr('ext.notes.delete', '删除便签'),
                                onPressed: () => s.deleteNote(note.id),
                                icon: Icon(
                                  RoseIcons.delete,
                                  size: 17,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _QuickNoteEditorBody extends StatefulWidget {
  const _QuickNoteEditorBody({
    required this.store,
    required this.onSaved,
  });

  final QuickNotesStore store;
  final Future<void> Function(String title, String content) onSaved;

  @override
  State<_QuickNoteEditorBody> createState() => _QuickNoteEditorBodyState();
}

class _QuickNoteEditorBodyState extends State<_QuickNoteEditorBody> {
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _contentCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final content = _contentCtrl.text.trim();
    if (content.isEmpty) return;
    final title = _titleCtrl.text.trim();
    setState(() {
      _saving = true;
    });
    await widget.onSaved(title, content);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = RoseTheme.colorsOf(context);
    final s = widget.store;
    return ListenableBuilder(
      listenable: s,
      builder: (BuildContext context, Widget? _) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              s.tr('ext.notes.field_title', '标题（可选）'),
              style: TextStyle(
                fontSize: 12,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: TextField(
                  controller: _titleCtrl,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              s.tr('ext.notes.field_content', '内容'),
              style: TextStyle(
                fontSize: 12,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: TextField(
                  controller: _contentCtrl,
                  autofocus: true,
                  minLines: 3,
                  maxLines: 6,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                TextButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: Text(s.tr('ext.notes.cancel', '取消')),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: Text(s.tr('ext.notes.save', '保存')),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
