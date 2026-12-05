/// 可回收的注册。重复调用 [dispose] 无副作用。
abstract interface class Disposable {
  /// 由回调构造一次性可回收对象。
  factory Disposable.from(void Function() onDispose) = _CallbackDisposable;

  /// 空实现，调用 [dispose] 无任何操作。
  static const Disposable empty = _NoopDisposable();

  void dispose();
}

final class _NoopDisposable implements Disposable {
  const _NoopDisposable();

  @override
  void dispose() {}
}

final class _CallbackDisposable implements Disposable {
  _CallbackDisposable(void Function() onDispose) : _onDispose = onDispose;

  void Function()? _onDispose;

  @override
  void dispose() {
    final fn = _onDispose;
    if (fn == null) return;
    _onDispose = null;
    fn();
  }
}

/// 一组注册，按登记的逆序回收。
///
/// 回收过程中某一项抛出异常不会阻断其余项的回收。
final class DisposableBag implements Disposable {
  DisposableBag({void Function(Object error, StackTrace stack)? onError})
      : _errorHandler = onError;

  final void Function(Object error, StackTrace stack)? _errorHandler;
  final List<Disposable> _items = <Disposable>[];
  bool _disposed = false;

  bool get isDisposed => _disposed;

  int get length => _items.length;

  T add<T extends Disposable>(T d) {
    if (_disposed) {
      _disposeSafely(d);
      return d;
    }
    _items.add(d);
    return d;
  }

  Disposable addCallback(void Function() onDispose) {
    return add(Disposable.from(onDispose));
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_items.isEmpty) return;
    final snapshot = List<Disposable>.of(_items);
    _items.clear();
    for (var i = snapshot.length - 1; i >= 0; i--) {
      _disposeSafely(snapshot[i]);
    }
  }

  void _disposeSafely(Disposable d) {
    try {
      d.dispose();
    } catch (error, stack) {
      _errorHandler?.call(error, stack);
    }
  }
}
