// Run with: dart tool/android/test_startup.dart
import 'dart:async';

import '../../lib/startup_services.dart';

void check(bool condition, String description) {
  if (!condition) throw StateError(description);
}

Future<void> main() async {
  final cases = <String, Future<void> Function()>{
    'consent callback failures stay in the SDK boundary': callbackFailure,
    'consent failure denies ads but does not poison retries': consentRetry,
    'privacy change invalidates both pending and cached consent': privacyChange,
    'effects do not create a player until needed': lazyAudio,
    'audio API errors are contained and the operation queue recovers':
        audioErrors,
    'failed audio creation is contained for the lifetime of the player':
        audioCreateFailure,
    'shared audio platform failure disables all players together':
        sharedAudioFailure,
    'audio creation finishing after disposal never plays': closeWhileCreating,
    'a stale sound does not play after backgrounding': stalePlayback,
  };
  for (final entry in cases.entries) {
    await entry.value().timeout(const Duration(seconds: 2));
    print('PASS ${entry.key}');
  }
}

Future<void> callbackFailure() async {
  void brokenSdkCallback() async {
    await Future<void>.value();
    throw StateError('missing handler');
  }

  final errors = <Object>[];
  final result = await optionalSdkCall(() {
    brokenSdkCallback();
    return Completer<bool>().future;
  }, (error, _) => errors.add(error));
  check(
    result == null && errors.length == 1,
    'SDK error leaked or allowed ads',
  );

  final longRunning = Completer<bool>();
  final timeout = await optionalSdkCall(
    () => longRunning.future.timeout(Duration.zero),
    (error, _) => errors.add(error),
  );
  longRunning.complete(true);
  await Future<void>.delayed(Duration.zero);
  check(timeout == null && errors.length == 2, 'late consent overrode timeout');
}

Future<void> consentRetry() async {
  var attempts = 0;
  final gate = AdStartupConsent((_) async {
    attempts++;
    if (attempts == 1) throw StateError('offline');
    return attempts == 3;
  });
  check(!await gate.check(), 'network error must deny ads');
  check(!await gate.check(), 'consent denied');
  check(await gate.check(), 'next successful request must recover');
  check(await gate.check() && attempts == 3, 'success should be shared');
}

Future<void> privacyChange() async {
  final first = Completer<bool>();
  var attempts = 0;
  final gate = AdStartupConsent((current) async {
    if (++attempts != 1) return false;
    final answer = await first.future;
    return current() && answer;
  });

  final pending = gate.check();
  check(
    identical(gate.check(), pending),
    'parallel banner loads must coalesce',
  );
  gate.beginPrivacyChange();
  check(!await gate.check(), 'no ads while privacy options are open');
  gate.endPrivacyChange();
  check(!await gate.check(), 'first check after privacy change is fresh');
  first.complete(true);
  check(!await pending, 'stale success authorized ads');

  final cached = AdStartupConsent((_) async => true);
  check(await cached.check(), 'positive check');
  cached.beginPrivacyChange();
  check(!await cached.check(), 'cached consent bypassed privacy modal');
}

Future<void> lazyAudio() async {
  var created = 0, released = 0, played = 0;
  final player = DeferredAudioPlayer(
    () async => ++created,
    (_) async => released++,
    (error, _) => throw error,
  );
  await player.use((_) async => played++, create: false);
  check(created == 0 && played == 0, 'stop created an unused player');
  await player.use((_) async => played++);
  await player.use((_) async => played++);
  check(created == 1 && played == 2, 'must reuse the native player');
  await player.close();
  await player.close();
  check(released == 1, 'release must be idempotent');
}

Future<void> audioErrors() async {
  var errors = 0, played = 0;
  final player = DeferredAudioPlayer(
    () async => Object(),
    (_) async => throw StateError('dispose error'),
    (_, __) => errors++,
  );
  await player.use((_) => throw StateError('synchronous audio error'));
  await player.use((_) async => throw StateError('async audio error'));
  await player.use((_) async => played++);
  await player.close();
  check(errors == 3 && played == 1, 'an error escaped or poisoned the queue');
}

Future<void> audioCreateFailure() async {
  var attempts = 0, errors = 0, played = 0, released = 0;
  final player = DeferredAudioPlayer<Object>(
    () {
      attempts++;
      throw StateError('audio unavailable');
    },
    (_) async => released++,
    (_, __) => errors++,
  );
  await player.use((_) async => played++);
  await player.use((_) async => played++);
  await player.close();
  check(
    attempts == 1 && errors == 1 && played == 0 && released == 0,
    'failed player must remain silent without attempting native cleanup',
  );
}

Future<void> sharedAudioFailure() async {
  var initializations = 0, errors = 0, played = 0;
  Future<bool?>? platform;
  void detachedError() async {
    await Future<void>.value();
    throw StateError('global audio channel missing');
  }

  Future<Object?> open() async {
    final ready = await (platform ??= optionalSdkCall(() {
      initializations++;
      detachedError();
      return Completer<bool>().future;
    }, (_, __) => errors++));
    return ready == true ? Object() : null;
  }

  final first =
      DeferredAudioPlayer(open, (_) async {}, (error, _) => throw error);
  final second =
      DeferredAudioPlayer(open, (_) async {}, (error, _) => throw error);
  await Future.wait([
    first.use((_) async => played++),
    second.use((_) async => played++),
  ]);
  check(initializations == 1 && errors == 1 && played == 0,
      'players must share a single guarded platform result');
  await first.close();
  await second.close();
}

Future<void> closeWhileCreating() async {
  var played = 0, released = 0;
  final started = Completer<void>();
  final creation = Completer<Object>();
  final player = DeferredAudioPlayer(
    () {
      started.complete();
      return creation.future;
    },
    (_) async => released++,
    (error, _) => throw error,
  );
  final pending = player.use((_) async => played++);
  await started.future;
  final closing = player.close();
  creation.complete(Object());
  await pending;
  await closing;
  check(played == 0 && released == 1, 'disposed player played or leaked');
}

Future<void> stalePlayback() async {
  var current = true, played = 0;
  final started = Completer<void>();
  final creation = Completer<Object>();
  final player = DeferredAudioPlayer(
    () {
      started.complete();
      return creation.future;
    },
    (_) async {},
    (error, _) => throw error,
  );
  final pending = player.use((_) async => played++, isCurrent: () => current);
  await started.future;
  current = false;
  creation.complete(Object());
  await pending;
  check(played == 0, 'stale playback started in the background');
  await player.close();
}
