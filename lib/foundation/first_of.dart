import 'dart:async';

/// The first thing that [stream] says, or its error. `Stream.first` would also
/// wait for the watch of a database to close, which nothing has to, and can
/// hang there.
Future<T> firstOf<T>(Stream<T> stream) {
  final first = Completer<T>();
  late final StreamSubscription<T> listening;
  void once(void Function() answer) {
    if (first.isCompleted) return;
    answer();
    unawaited(listening.cancel());
  }

  listening = stream.listen(
    (value) => once(() => first.complete(value)),
    onError: (Object error, StackTrace stack) =>
        once(() => first.completeError(error, stack)),
  );
  return first.future;
}
