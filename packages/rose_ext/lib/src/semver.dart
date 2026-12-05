/// 语义化版本解析、比较与范围匹配（纯 Dart，不依赖 Flutter）。
final class SemVer implements Comparable<SemVer> {
  const SemVer(
    this.major,
    this.minor,
    this.patch, {
    this.preRelease = const [],
    this.build,
  });

  final int major;
  final int minor;
  final int patch;
  final List<String> preRelease;
  final String? build;

  bool get isPreRelease => preRelease.isNotEmpty;

  static final RegExp _pattern = RegExp(
    r'^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)'
    r'(?:-([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?'
    r'(?:\+([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?$',
  );

  static final RegExp _numericId = RegExp(r'^(0|[1-9]\d*)$');

  /// 解析语义化版本，失败抛 [FormatException]。
  static SemVer parse(String input) {
    final trimmed = input.trim();
    final match = _pattern.firstMatch(trimmed);
    if (match == null) {
      throw FormatException('无效的语义化版本: "$input"');
    }
    final major = int.parse(match.group(1)!);
    final minor = int.parse(match.group(2)!);
    final patch = int.parse(match.group(3)!);
    final preRaw = match.group(4);
    final build = match.group(5);
    final pre = preRaw == null
        ? const <String>[]
        : List<String>.unmodifiable(preRaw.split('.'));
    for (final part in pre) {
      if (part.isEmpty) {
        throw FormatException('语义化版本预发布标识不能为空: "$input"');
      }
      if (RegExp(r'^0\d+$').hasMatch(part)) {
        throw FormatException('语义化版本数字预发布标识不能含前导零: "$input"');
      }
    }
    return SemVer(major, minor, patch, preRelease: pre, build: build);
  }

  /// 尝试解析语义化版本，格式不合法时返回 `null`。
  static SemVer? tryParse(String input) {
    try {
      return parse(input);
    } on FormatException {
      return null;
    }
  }

  @override
  int compareTo(SemVer other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);

    if (preRelease.isEmpty && other.preRelease.isEmpty) return 0;
    if (preRelease.isEmpty) return 1;
    if (other.preRelease.isEmpty) return -1;

    final minLen = preRelease.length < other.preRelease.length
        ? preRelease.length
        : other.preRelease.length;
    for (var i = 0; i < minLen; i++) {
      final a = preRelease[i];
      final b = other.preRelease[i];
      if (a == b) continue;
      final aNum = _numericId.hasMatch(a);
      final bNum = _numericId.hasMatch(b);
      if (aNum && bNum) {
        return int.parse(a).compareTo(int.parse(b));
      }
      if (aNum) return -1;
      if (bNum) return 1;
      return a.compareTo(b);
    }
    return preRelease.length.compareTo(other.preRelease.length);
  }

  bool operator <(SemVer other) => compareTo(other) < 0;
  bool operator <=(SemVer other) => compareTo(other) <= 0;
  bool operator >(SemVer other) => compareTo(other) > 0;
  bool operator >=(SemVer other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SemVer &&
          major == other.major &&
          minor == other.minor &&
          patch == other.patch &&
          _listEquals(preRelease, other.preRelease) &&
          build == other.build;

  @override
  int get hashCode =>
      Object.hash(major, minor, patch, Object.hashAll(preRelease), build);

  @override
  String toString() {
    final buf = StringBuffer('$major.$minor.$patch');
    if (preRelease.isNotEmpty) {
      buf.write('-${preRelease.join('.')}');
    }
    if (build != null) {
      buf.write('+$build');
    }
    return buf.toString();
  }
}

enum _RangeOp { eq, gt, gte, lt, lte }

final class _Comparator {
  const _Comparator(this.op, this.version);

  final _RangeOp op;
  final SemVer version;

  bool matches(SemVer candidate) {
    final cmp = candidate.compareTo(version);
    return switch (op) {
      _RangeOp.eq => cmp == 0,
      _RangeOp.gt => cmp > 0,
      _RangeOp.gte => cmp >= 0,
      _RangeOp.lt =>
        cmp < 0 &&
            !(candidate.isPreRelease &&
                !version.isPreRelease &&
                candidate.major == version.major &&
                candidate.minor == version.minor &&
                candidate.patch == version.patch),
      _RangeOp.lte => cmp <= 0,
    };
  }
}

/// 语义化版本范围。
///
/// 支持：
/// - 精确版本：`1.2.3`、`=1.2.3`
/// - 脱字符范围：`^1.2.3`（`>=1.2.3 <2.0.0`）、`^0.2.3`（`>=0.2.3 <0.3.0`）、`^0.0.3`（`>=0.0.3 <0.0.4`）
/// - 比较器组合（空白分隔）：`>=1.0.0 <2.0.0`、`>=1.0.0 <=1.5.0`、`>1.0.0 <2.0.0` 等
final class SemVerRange {
  SemVerRange._(this.source, this._comparators);

  final String source;
  final List<_Comparator> _comparators;

  static SemVerRange parse(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw FormatException('版本范围不能为空');
    }
    final tokens = trimmed.split(RegExp(r'\s+'));
    final comparators = <_Comparator>[];
    for (final token in tokens) {
      if (token.startsWith('^')) {
        final v = SemVer.parse(token.substring(1));
        final SemVer upper;
        if (v.major > 0) {
          upper = SemVer(v.major + 1, 0, 0);
        } else if (v.minor > 0) {
          upper = SemVer(0, v.minor + 1, 0);
        } else {
          upper = SemVer(0, 0, v.patch + 1);
        }
        comparators.add(_Comparator(_RangeOp.gte, v));
        comparators.add(_Comparator(_RangeOp.lt, upper));
      } else if (token.startsWith('>=')) {
        comparators.add(_Comparator(_RangeOp.gte, SemVer.parse(token.substring(2))));
      } else if (token.startsWith('<=')) {
        comparators.add(_Comparator(_RangeOp.lte, SemVer.parse(token.substring(2))));
      } else if (token.startsWith('>')) {
        comparators.add(_Comparator(_RangeOp.gt, SemVer.parse(token.substring(1))));
      } else if (token.startsWith('<')) {
        comparators.add(_Comparator(_RangeOp.lt, SemVer.parse(token.substring(1))));
      } else if (token.startsWith('=')) {
        comparators.add(_Comparator(_RangeOp.eq, SemVer.parse(token.substring(1))));
      } else {
        comparators.add(_Comparator(_RangeOp.eq, SemVer.parse(token)));
      }
    }
    return SemVerRange._(trimmed, List<_Comparator>.unmodifiable(comparators));
  }

  static SemVerRange? tryParse(String input) {
    try {
      return parse(input);
    } on FormatException {
      return null;
    }
  }

  /// 判断 [version] 是否落在当前范围内。
  bool allows(SemVer version) {
    if (version.isPreRelease) {
      // SemVer 范围规则：只有某个比较器的主次修订号与候选预发布版本一致且本身也带预发布标识时才匹配。
      final hasMatchingPre = _comparators.any(
        (c) =>
            c.version.isPreRelease &&
            c.version.major == version.major &&
            c.version.minor == version.minor &&
            c.version.patch == version.patch,
      );
      if (!hasMatchingPre) return false;
    }
    for (final c in _comparators) {
      if (!c.matches(version)) return false;
    }
    return true;
  }

  /// 便捷方法：先解析字符串再判断。
  bool allowsString(String version) => allows(SemVer.parse(version));

  /// 若范围的下界高于 [host]，返回 `true`（表示扩展需要更新的宿主版本）。
  bool requiresNewerThan(SemVer host) {
    for (final c in _comparators) {
      if ((c.op == _RangeOp.gte || c.op == _RangeOp.eq) && host < c.version) {
        return true;
      }
      if (c.op == _RangeOp.gt && host <= c.version) {
        return true;
      }
    }
    return false;
  }

  @override
  String toString() => source;
}

bool _listEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
