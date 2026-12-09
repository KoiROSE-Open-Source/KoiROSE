import 'package:flutter/foundation.dart';
import 'package:rose_ext/rose_ext.dart';

import 'remarks.dart';

const String remarksStorageKey = 'remarks.v1';

class RemarksStore extends ChangeNotifier {
  RemarksStore(this._storage) {
    try {
      final raw = _storage.get<Object?>(remarksStorageKey);
      if (raw != null) {
        if (raw is! String) throw const FormatException('Unexpected type');
        _remarks = decodeRemarks(raw);
      }
    } catch (_) {
      loadFailed = true;
    }
  }

  final StorageHost _storage;
  Map<String, UserRemark> _remarks = <String, UserRemark>{};
  bool _active = true;
  bool _saving = false;
  bool loadFailed = false;

  bool get active => _active;
  Iterable<UserRemark> get entries => _remarks.values;

  UserRemark? find(String uid) => _remarks[uid];
  String exportJson() => encodeRemarks(_remarks);

  Future<String?> change({
    required String uid,
    required String remark,
    required String originalName,
    required UserRemark? previous,
  }) async {
    final error = _writeError();
    if (error != null) return error;
    if (!validUid(uid)) return '此用户没有可用的 UID。';
    if (_remarks[uid] != previous) return '这条备注已更新，请重新打开编辑。';

    final text = remark.trim();
    final updated = Map<String, UserRemark>.of(_remarks);
    if (text.isEmpty) {
      updated.remove(uid);
    } else {
      if (!validRemark(text)) return '请输入一行简短的备注。';
      updated[uid] = UserRemark(uid, text, rememberName(originalName));
    }
    return await _commit(updated);
  }

  Future<String?> merge(Map<String, UserRemark> imported) async {
    final error = _writeError();
    if (error != null) return error;
    final updated = Map<String, UserRemark>.of(_remarks);
    updated.addAll(imported);
    return await _commit(updated);
  }

  String? _writeError() {
    if (!_active) return '扩展已停用。';
    if (loadFailed) return '本地备注读取失败，已暂停写入以保留原数据。';
    if (_saving) return '正在保存，请稍后重试。';
    return null;
  }

  Future<String?> _commit(Map<String, UserRemark> updated) async {
    if (updated.length > maxRemarks) return '最多可存储 1000 条备注。';
    _saving = true;
    try {
      await _storage.set(remarksStorageKey, encodeRemarks(updated));
      if (!_active) return '扩展已停用。';
      _remarks = updated;
    } catch (_) {
      return '备注写入失败，请重试。';
    } finally {
      _saving = false;
    }
    notifyListeners();
    return null;
  }

  @override
  void dispose() {
    if (!_active) return;
    _active = false;
    _remarks.clear();
    notifyListeners();
    super.dispose();
  }
}
