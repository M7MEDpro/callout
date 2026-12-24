import 'changes.dart';
import 'models.dart';

/// The office. Throws [NoSignal] when it can't be reached, and [Refused] when
/// it was reached and said no.
abstract interface class Remote {
  Future<Day> day();
  Future<void> send(Change c);
}

class NoSignal implements Exception {
  const NoSignal();
}

class Refused implements Exception {
  const Refused(this.why);
  final String why;
}

/// Somewhere on the phone to keep one string under a name.
abstract interface class Shelf {
  String? read(String key);
  Future<void> write(String key, String value);
}

class MemoryShelf implements Shelf {
  final Map<String, String> kept = {};
  @override
  String? read(String key) => kept[key];
  @override
  Future<void> write(String key, String value) async => kept[key] = value;
}
