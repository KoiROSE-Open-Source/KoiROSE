/// 位置的调用方传给贡献者的上下文，按位置不同携带不同的键。
typedef SlotArgs = Map<String, Object?>;

/// 带类型的位置键（纯 Dart，不依赖 Flutter）。
final class SlotKey<T extends Object> {
  const SlotKey(this.name);

  final String name;

  Type get valueType => T;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SlotKey<T> && other.name == name && other.valueType == T;

  @override
  int get hashCode => Object.hash(name, T);

  @override
  String toString() => 'SlotKey<$T>($name)';
}
