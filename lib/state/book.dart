import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/changes.dart';
import '../data/demo_remote.dart';
import '../data/models.dart';
import '../data/outbox.dart';
import '../data/remote.dart';

final shelfProvider = Provider<Shelf>((_) => MemoryShelf());

/// Overridden in `main` when Supabase keys are supplied.
final remoteProvider = Provider<Remote>(
  (ref) => DemoRemote(
    ref.watch(shelfProvider),
    now: ref.watch(nowProvider),
    pace: const Duration(milliseconds: 380),
  ),
);
final nowProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Opens the camera and gives back where the picture was put, or null.
typedef TakePhoto = Future<String?> Function(String shotId, {bool gallery});
final cameraProvider = Provider<TakePhoto>(
  (_) =>
      (_, {gallery = false}) async => null,
);

/// Only the demo can pretend to lose its signal or lend you a photo.
final demoProvider = Provider<DemoRemote?>((ref) {
  final r = ref.watch(remoteProvider);
  return r is DemoRemote ? r : null;
});

@immutable
class Book {
  const Book(this.day, this.waiting, this.online, this.refusal);
  final Day? day;
  final int waiting;
  final bool online;
  final String? refusal;
}

class BookNotifier extends Notifier<Book> {
  late Outbox _box;

  @override
  Book build() {
    _box = Outbox(ref.watch(remoteProvider), ref.watch(shelfProvider));
    ref.onDispose(_box.dispose);
    _box.addListener(() => state = _look());
    Future.microtask(_box.sync);
    return _look();
  }

  Book _look() => Book(_box.day, _box.waiting, _box.online, _box.refusal);

  DateTime get _now => ref.read(nowProvider)();
  Future<void> _do(Kind k, String job, [Map<String, dynamic> d = const {}]) =>
      _box.add(Change(k, job, d, at: _now));

  Future<void> sync() => _box.sync();
  void heard() => _box.clearRefusal();

  Future<void> start(Job j) => _do(Kind.start, j.id);
  Future<void> check(Job j, Check c, {required bool done}) =>
      _do(Kind.check, j.id, {'check': c.id, 'done': done});
  Future<void> use(Job j, Part p, int count) =>
      _do(Kind.part, j.id, {'part': p.id, 'count': count});
  Future<void> note(Job j, String text) => _do(Kind.note, j.id, {'text': text});
  Future<void> fail(Job j, Reason r) =>
      _do(Kind.fail, j.id, {'reason': r.name});

  /// [at] is when the phone was handed over, so nobody pays for signing.
  Future<void> finish(Job j, String name, Strokes s, DateTime at) => _box.add(
    Change(Kind.finish, j.id, {
      'name': name,
      'signature': strokesOut(s),
    }, at: at),
  );
  Future<void> restock() => _do(Kind.restock, '');

  /// Takes a photo, or files [path] if there already is one.
  Future<void> photo(
    Job j,
    When w, {
    bool gallery = false,
    String? path,
  }) async {
    final id = newId();
    path ??= await ref.read(cameraProvider)(id, gallery: gallery);
    if (path == null) return;
    await _do(Kind.shot, j.id, {'shot': id, 'when': w.name, 'path': path});
  }
}

final bookProvider = NotifierProvider<BookNotifier, Book>(BookNotifier.new);
