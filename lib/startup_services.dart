import 'dart:async';

// Scope uncaught callback errors to the optional SDK operation that owns them.
// Some plugin APIs return void even though the work inside them is async.
Future<T?> optionalSdkCall<T>(
  Future<T> Function() call,
  void Function(Object error, StackTrace stack) onError,
) {
  final result = Completer<T?>();
  void fail(Object error, StackTrace stack) {
    if (result.isCompleted) return;
    result.complete(null);
    onError(error, stack);
  }

  runZonedGuarded(() async {
    try {
      final value = await call();
      if (!result.isCompleted) result.complete(value);
    } catch (error, stack) {
      fail(error, stack);
    }
  }, fail);
  return result.future;
}

// Each player owns its queue. No plugin calls are made until an operation
// actually needs a player. Stop/dispose must not instantiate an unused player.
class DeferredAudioPlayer<T extends Object> {
  DeferredAudioPlayer(this._create, this._release, this._onError);

  final Future<T?> Function() _create;
  final Future<void> Function(T) _release;
  final void Function(Object, StackTrace) _onError;
  Future<void> _tail = Future.value();
  T? _player;
  bool _triedCreating = false, _closed = false;

  Future<void> use(
    Future<void> Function(T) operation, {
    bool create = true,
    bool Function()? isCurrent,
  }) {
    if (_closed) return Future.value();
    return _tail = _tail.then((_) async {
      if (_closed || isCurrent?.call() == false) return;
      if (_player == null && create && !_triedCreating) {
        _triedCreating = true;
        _player = await optionalSdkCall<T?>(_create, _onError);
      }
      final player = _player;
      if (_closed || player == null || isCurrent?.call() == false) return;
      try {
        await operation(player);
      } catch (error, stack) {
        _onError(error, stack);
      }
    });
  }

  Future<void> close() {
    if (_closed) return _tail;
    _closed = true;
    return _tail = _tail.then((_) async {
      final player = _player;
      _player = null;
      if (player == null) return;
      try {
        await _release(player);
      } catch (error, stack) {
        _onError(error, stack);
      }
    });
  }
}

// Consent is shared by banner loads but invalidated before the privacy form
// opens. A completion from before that form can never authorize a banner.
class AdStartupConsent {
  AdStartupConsent(this._request);

  final Future<bool> Function(bool Function() isCurrent) _request;
  Future<bool>? _pending;
  int _generation = 0;
  bool _allowed = false, _changing = false;

  Future<bool> check() {
    if (_changing) return Future.value(false);
    if (_allowed) return Future.value(true);
    return _pending ??= _check(_generation);
  }

  Future<bool> _check(int generation) async {
    bool current() => generation == _generation && !_changing;
    try {
      final allowed = await Future.sync(() => _request(current));
      if (!current()) return false;
      return _allowed = allowed;
    } catch (_) {
      return false;
    } finally {
      if (current()) _pending = null;
    }
  }

  void beginPrivacyChange() {
    _changing = true;
    _invalidate();
  }

  void endPrivacyChange() {
    _invalidate();
    _changing = false;
  }

  void _invalidate() {
    _generation++;
    _pending = null;
    _allowed = false;
  }
}
