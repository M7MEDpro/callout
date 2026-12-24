import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'changes.dart';
import 'models.dart';
import 'remote.dart';

/// Keeps the day on the phone. Work goes into [waiting] and onto the shelf at
/// once; sending happens behind it, in order, and starts again by itself.
class Outbox extends ChangeNotifier {
  Outbox(this._remote, this._shelf, {this.retry = const Duration(seconds: 8)}) {
    try {
      final kept = jsonDecode(_shelf.read(_key) ?? 'null');
      if (kept is Map) {
        _office = Day.of(kept['day'] as Map);
        _waiting.addAll([
          for (final c in kept['waiting'] as List) Change.of(c as Map),
        ]);
        _replay();
      }
    } on Object {
      // Written by an older version. The office still has the day.
      _office = null;
      _waiting.clear();
    }
  }

  static const _key = 'outbox';
  final Remote _remote;
  final Shelf _shelf;
  final Duration retry;

  Day? _office, _seen;
  final _waiting = <Change>[];
  Timer? _again;
  Future<void>? _busy;
  bool _gone = false;

  /// What to show: null only the first time, before anything has loaded.
  Day? get day => _seen;
  int get waiting => _waiting.length;
  bool get online => _online;
  bool _online = true;

  /// The last thing the office turned down, until it has been read.
  String? get refusal => _refusal;
  String? _refusal;
  void clearRefusal() {
    _refusal = null;
    notifyListeners();
  }

  void _replay() =>
      _seen = _office == null ? null : _waiting.fold<Day>(_office!, apply);

  Future<void> _keep() => _shelf.write(
    _key,
    jsonEncode({
      'day': _office?.toJson(),
      'waiting': [for (final c in _waiting) c.toJson()],
    }),
  );

  /// Returns once it is safe on the phone. It doesn't wait for the office.
  Future<void> add(Change c) async {
    _waiting.add(c);
    _replay();
    notifyListeners();
    await _keep();
    unawaited(sync());
  }

  /// Sends what's waiting, then asks for the day again. Only one runs at a time.
  Future<void> sync() => _busy ??= _sync().whenComplete(() => _busy = null);

  Future<void> _sync() async {
    _again?.cancel();
    try {
      while (_waiting.isNotEmpty && !_gone) {
        final c = _waiting.first;
        var taken = true;
        try {
          await _remote.send(c);
        } on Refused catch (e) {
          _refusal = e.why;
          taken = false;
        }
        _online = true;
        // It's the office's now, one way or the other.
        _waiting.remove(c);
        if (_office != null && taken) _office = apply(_office!, c);
        _replay();
        await _keep();
        if (!_gone) notifyListeners();
      }
      final fresh = await _remote.day();
      if (_gone) return;
      _online = true;
      _office = fresh;
      _replay();
      await _keep();
    } on NoSignal {
      _online = false;
      if (!_gone) _again = Timer(retry, sync);
    }
    if (_gone) return;
    notifyListeners();
    // Something may have been added while the day was on its way.
    if (_online && _waiting.isNotEmpty) scheduleMicrotask(sync);
  }

  @override
  void dispose() {
    _gone = true;
    _again?.cancel();
    super.dispose();
  }
}
