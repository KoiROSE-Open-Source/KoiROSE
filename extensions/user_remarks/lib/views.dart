// The published rosex bindings export this Material library.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:rose_ext/rose_ext.dart';
import 'package:rose_ext/ui.dart';

import 'remarks.dart';
import 'store.dart';

Widget guardedRemarkView(RemarksStore store, Widget child) {
  return ListenableBuilder(
    listenable: store,
    child: child,
    builder: (BuildContext context, Widget? content) {
      if (store.active) return content!;
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('用户昵称备注已停用。'),
      );
    },
  );
}

Future<void> showRemarkEditor(
  BuildContext context,
  RoseHost host,
  RemarksStore store,
  String uid,
  String fallbackName,
) async {
  if (!store.active) return;
  final previous = store.find(uid);
  final liveName = host.user.byUid(uid)?.name ?? '';
  final originalName = liveName.isEmpty ? fallbackName : liveName;
  var dialogOpen = true;
  try {
    await host.ui.showModal<void>(
      context,
      title: '设置备注',
      maxDialogWidth: 440,
      builder: (BuildContext modalContext) => guardedRemarkView(
        store,
        _RemarkEditor(
          store: store,
          uid: uid,
          originalName: originalName,
          previous: previous,
          isOpen: () => dialogOpen,
        ),
      ),
    );
  } finally {
    dialogOpen = false;
  }
}

class RemarksPanel extends StatefulWidget {
  const RemarksPanel({
    super.key,
    required this.host,
    required this.store,
    required this.roomUpdates,
  });

  final RoseHost host;
  final RemarksStore store;
  final Listenable roomUpdates;

  @override
  State<RemarksPanel> createState() => _RemarksPanelState();
}

class _RemarksPanelState extends State<RemarksPanel> {
  final TextEditingController _search = TextEditingController();
  bool _showRoom = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _selectRoom(bool showRoom) {
    setState(() {
      _showRoom = showRoom;
    });
  }

  void _refresh() {
    setState(() {});
  }

  Future<void> _transfer(bool exporting) async {
    final store = widget.store;
    if (!store.active) return;
    await widget.host.ui.showModal<void>(
      context,
      title: exporting ? '导出备注' : '导入备注',
      builder: (BuildContext modalContext) => guardedRemarkView(
        store,
        _RemarkTransfer(host: widget.host, store: store, exporting: exporting),
      ),
    );
  }

  List<UserRemark> _rows() {
    final store = widget.store;
    final members = <String, String>{};
    for (final user in widget.host.room.members) {
      if (validUid(user.uid)) members[user.uid] = user.name;
    }

    final query = _search.text.trim().toLowerCase();
    final rows = <UserRemark>[];
    final Iterable<String> uids = _showRoom
        ? members.keys
        : store.entries.map((UserRemark item) => item.uid);
    for (final uid in uids) {
      final saved = store.find(uid);
      final name = members[uid] ?? saved?.originalName ?? '';
      final remark = saved?.remark ?? '';
      if (uid.toLowerCase().contains(query) ||
          name.toLowerCase().contains(query) ||
          remark.toLowerCase().contains(query)) {
        rows.add(UserRemark(uid, remark, name));
      }
    }
    rows.sort((UserRemark a, UserRemark b) {
      final result = _displayName(a)
          .toLowerCase()
          .compareTo(_displayName(b).toLowerCase());
      return result == 0 ? a.uid.compareTo(b.uid) : result;
    });
    return rows;
  }

  String _displayName(UserRemark row) {
    if (row.remark.isNotEmpty) return row.remark;
    return row.originalName.isEmpty ? row.uid : row.originalName;
  }

  Widget _results() {
    return ListenableBuilder(
      listenable: widget.roomUpdates,
      builder: (BuildContext context, Widget? child) {
        if (!widget.store.active) return const SizedBox.shrink();
        final rows = _rows();
        if (rows.isEmpty) {
          return ListView(
            children: <Widget>[
              RoseEmptyState(
                icon: RoseIcons.search,
                title: _search.text.trim().isNotEmpty
                    ? '找不到匹配的用户'
                    : (_showRoom ? '当前房间没有可显示的成员' : '还没有用户备注'),
              ),
            ],
          );
        }
        return ListView.builder(
          itemCount: rows.length,
          itemBuilder: (BuildContext context, int index) {
            final row = rows[index];
            final original = row.originalName.isEmpty ? '未知' : row.originalName;
            return ListTile(
              leading: const Icon(RoseIcons.person),
              title: Text(
                _displayName(row),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                row.remark.isEmpty
                    ? 'UID  ${row.uid}'
                    : '原昵称  $original\nUID  ${row.uid}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(RoseIcons.edit),
              onTap: () => showRemarkEditor(
                context,
                widget.host,
                widget.store,
                row.uid,
                row.originalName,
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (BuildContext context, Widget? child) {
        if (!store.active) return const SizedBox.shrink();
        if (store.loadFailed) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Text('本地备注读取失败，已暂停写入以保留原数据。'),
          );
        }
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final content = Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: <Widget>[
                      ChoiceChip(
                        label: const Text('已保存'),
                        selected: !_showRoom,
                        onSelected: (bool _) => _selectRoom(false),
                      ),
                      ChoiceChip(
                        label: const Text('当前房间'),
                        selected: _showRoom,
                        onSelected: (bool _) => _selectRoom(true),
                      ),
                      if (_showRoom)
                        IconButton(
                          tooltip: '刷新成员',
                          icon: const Icon(RoseIcons.refresh),
                          onPressed: _refresh,
                        ),
                      TextButton(
                        onPressed: () => _transfer(false),
                        child: const Text('导入'),
                      ),
                      TextButton(
                        onPressed: () => _transfer(true),
                        child: const Text('导出'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  RoseSearchField(
                    controller: _search,
                    hintText: '搜索备注、原昵称或 UID',
                    onChanged: (String _) => _refresh(),
                  ),
                  const SizedBox(height: 6),
                  Expanded(child: _results()),
                ],
              ),
            );
            if (constraints.hasBoundedHeight) return content;
            return SizedBox(height: 480, child: content);
          },
        );
      },
    );
  }
}

class _RemarkEditor extends StatefulWidget {
  const _RemarkEditor({
    required this.store,
    required this.uid,
    required this.originalName,
    required this.previous,
    required this.isOpen,
  });

  final RemarksStore store;
  final String uid;
  final String originalName;
  final UserRemark? previous;
  final bool Function() isOpen;

  @override
  State<_RemarkEditor> createState() => _RemarkEditorState();
}

class _RemarkEditorState extends State<_RemarkEditor> {
  final TextEditingController _text = TextEditingController();
  bool _working = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _text.text = widget.previous?.remark ?? '';
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit(bool deleting) async {
    if (_working || !widget.store.active) return;
    final remark = _text.text.trim();
    if (!deleting && !validRemark(remark)) {
      setState(() {
        _error = '请输入一行非空备注，最多 128 个字符（部分表情计 2 个）。';
      });
      return;
    }
    setState(() {
      _working = true;
      _error = null;
    });

    final result = await widget.store.change(
      uid: widget.uid,
      remark: deleting ? '' : remark,
      originalName: widget.originalName,
      previous: widget.previous,
    );
    if (!mounted || !widget.isOpen() || !widget.store.active) return;
    if (result == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _working = false;
      _error = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.originalName.isEmpty ? '未知' : widget.originalName;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text('原昵称  $name'),
          Text('UID  ${widget.uid}'),
          const SizedBox(height: 12),
          const Text('本机备注'),
          TextField(
            controller: _text,
            autofocus: true,
            enabled: !_working,
            onSubmitted: (String _) => _submit(false),
          ),
          if (_error != null) _ErrorText(_error!),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: <Widget>[
              if (widget.previous != null)
                TextButton(
                  onPressed: _working ? null : () => _submit(true),
                  child: const Text('删除备注'),
                ),
              TextButton(
                onPressed: _working ? null : () => Navigator.of(context).pop(),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: _working ? null : () => _submit(false),
                child: const Text('保存'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RemarkTransfer extends StatefulWidget {
  const _RemarkTransfer({
    required this.host,
    required this.store,
    required this.exporting,
  });

  final RoseHost host;
  final RemarksStore store;
  final bool exporting;

  @override
  State<_RemarkTransfer> createState() => _RemarkTransferState();
}

class _RemarkTransferState extends State<_RemarkTransfer> {
  final TextEditingController _text = TextEditingController();
  bool _working = false;
  String? _status;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.exporting) _text.text = widget.store.exportJson();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _showStatus(String status, bool failed) {
    if (!mounted || !widget.store.active) return;
    setState(() {
      _working = false;
      _status = status;
      _failed = failed;
    });
  }

  Future<void> _apply() async {
    if (_working || !widget.store.active) return;
    setState(() {
      _working = true;
      _status = null;
    });

    if (widget.exporting) {
      try {
        await widget.host.ui.copyText(_text.text);
        _showStatus('JSON 已复制。', false);
      } catch (_) {
        _showStatus('复制失败，可选中文本手动复制。', true);
      }
      return;
    }

    Map<String, UserRemark> imported;
    try {
      imported = decodeRemarks(_text.text.trim());
    } catch (_) {
      _showStatus('无法导入。请检查 JSON 版本、字段、条数和重复的 UID。', true);
      return;
    }
    final result = await widget.store.merge(imported);
    if (result != null) {
      _showStatus(result, true);
    } else {
      if (mounted && widget.store.active) _text.clear();
      _showStatus('已导入 ${imported.length} 条备注。', false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final exporting = widget.exporting;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            exporting
                ? 'JSON 包含 UID、备注和保存时的原昵称。'
                : '粘贴导出的 JSON。同 UID 的备注将被覆盖，其余备注会保留。',
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _text,
            readOnly: exporting,
            enabled: !_working,
            minLines: 3,
            maxLines: 5,
          ),
          if (_status != null) _failed ? _ErrorText(_status!) : Text(_status!),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('关闭'),
              ),
              FilledButton(
                onPressed: _working ? null : _apply,
                child: Text(exporting ? '复制 JSON' : '合并导入'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      message,
      style: TextStyle(color: RoseTheme.colorsOf(context).error),
    ),
  );
}
