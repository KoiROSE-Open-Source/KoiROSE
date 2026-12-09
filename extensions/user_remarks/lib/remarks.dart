import 'dart:convert';

const int maxRemarks = 1000;
const int maxRemarkUnits = 128;
const int _maxUidUnits = 128;
const int _maxNameUnits = 256;
const int _maxJsonUnits = 2000000;
const String _format = 'koirose-user-remarks';

class UserRemark {
  const UserRemark(this.uid, this.remark, this.originalName);

  final String uid;
  final String remark;
  final String originalName;
}

bool validUid(String uid) =>
    uid.isNotEmpty &&
    uid.length <= _maxUidUnits &&
    !_hasControl(uid) &&
    uid == uid.trim();

bool validRemark(String remark) =>
    remark.isNotEmpty &&
    remark.length <= maxRemarkUnits &&
    !_hasControl(remark);

bool _hasControl(String value) {
  for (var i = 0; i < value.length; i++) {
    final n = value.codeUnitAt(i);
    if (n < 32 || (n >= 127 && n <= 159) || n == 8232 || n == 8233) {
      return true;
    }
  }
  return false;
}

String rememberName(String name) {
  final trimmed = name.trim();
  return trimmed.length <= _maxNameUnits && !_hasControl(trimmed)
      ? trimmed
      : '';
}

String encodeRemarks(Map<String, UserRemark> remarks) {
  final rows = <Map<String, Object?>>[];
  for (final row in remarks.values) {
    rows.add(<String, Object?>{
      'uid': row.uid,
      'remark': row.remark,
      'originalName': row.originalName,
    });
  }
  return jsonEncode(<String, Object?>{
    'format': _format,
    'version': 1,
    'remarks': rows,
  });
}

Map<String, UserRemark> decodeRemarks(String source) {
  if (source.length > _maxJsonUnits) {
    throw const FormatException('JSON 文本过长。');
  }
  final Object? decoded = jsonDecode(source);
  if (decoded is! Map ||
      decoded['format'] != _format ||
      decoded['version'] is! int ||
      decoded['version'] != 1) {
    throw const FormatException('需要用户昵称备注扩展导出的第 1 版 JSON。');
  }
  final Object? rows = decoded['remarks'];
  if (rows is! List || rows.length > maxRemarks) {
    throw const FormatException('备注列表无效，最多可存储 1000 条。');
  }

  final result = <String, UserRemark>{};
  for (var i = 0; i < rows.length; i++) {
    final Object? row = rows[i];
    if (row is! Map) {
      throw FormatException('第 ${i + 1} 条备注的格式无效。');
    }
    final Object? uid = row['uid'];
    final Object? rawRemark = row['remark'];
    final Object? rawName = row['originalName'];
    if (uid is! String ||
        !validUid(uid) ||
        rawRemark is! String ||
        !validRemark(rawRemark.trim()) ||
        rawName is! String ||
        rawName != rememberName(rawName)) {
      throw FormatException('第 ${i + 1} 条备注的 UID、备注或原昵称无效。');
    }
    if (result.containsKey(uid)) {
      throw FormatException('第 ${i + 1} 条备注使用了重复的 UID。');
    }
    result[uid] = UserRemark(uid, rawRemark.trim(), rawName);
  }
  return result;
}
