import 'dart:math';

import 'models.dart';

enum Kind { start, check, part, shot, note, finish, fail, restock }

/// One thing the technician did. It is written to the phone first and sent
/// when there is signal. The id is made here, so sending it twice does nothing.
class Change {
  Change(this.kind, this.job, this.data, {required this.at, String? id})
    : id = id ?? newId();

  final String id;
  final Kind kind;

  /// Empty for the van, which isn't part of any job.
  final String job;
  final Map<String, dynamic> data;
  final DateTime at;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'job': job,
    'data': data,
    'at': at.toUtc().toIso8601String(),
  };
  factory Change.of(Map j) => Change(
    Kind.values.byName(j['kind'] as String),
    j['job'] as String,
    (j['data'] as Map).cast(),
    at: DateTime.parse(j['at'] as String).toLocal(),
    id: j['id'] as String,
  );
}

final _random = Random.secure();

/// A version 4 uuid.
String newId() {
  final b = List.generate(16, (_) => _random.nextInt(256));
  b[6] = b[6] & 0x0f | 0x40;
  b[8] = b[8] & 0x3f | 0x80;
  final h = [for (final x in b) x.toRadixString(16).padLeft(2, '0')].join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

/// The day after [c] happened. What you see is always the office's last word
/// with everything still waiting to be sent replayed on top, so nothing you
/// did ever flickers away while the phone catches up.
Day apply(Day day, Change c) {
  if (c.kind == Kind.restock) {
    return Day(day.date, day.jobs, [
      for (final p in day.van) p.short > 0 ? p.holding(p.keep) : p,
    ]);
  }
  final i = day.jobs.indexWhere((j) => j.id == c.job);
  if (i < 0) return day;
  final j = day.jobs[i];
  if (j.over) return day;

  var van = day.van;
  final d = c.data;
  final next = switch (c.kind) {
    Kind.start =>
      j.stage == Stage.waiting
          ? j.copy(stage: Stage.started, startedAt: c.at)
          : j,
    Kind.check => j.copy(
      checks: [
        for (final x in j.checks)
          x.id == d['check']
              ? Check(x.id, x.label, done: d['done'] as bool)
              : x,
      ],
    ),
    Kind.part => () {
      final id = d['part'] as String;
      final want = d['count'] as int;
      final had = j.used[id] ?? 0;
      van = [
        for (final p in van)
          p.id == id ? p.holding(max(0, p.inVan + had - want)) : p,
      ];
      return j.copy(
        used: {
          for (final e in j.used.entries)
            if (e.key != id) e.key: e.value,
          if (want > 0) id: want,
        },
      );
    }(),
    Kind.shot => j.copy(
      shots: [
        for (final s in j.shots)
          if (s.when.name != d['when']) s,
        Shot(
          d['shot'] as String,
          When.values.byName(d['when'] as String),
          d['path'] as String,
        ),
      ],
    ),
    Kind.note => j.copy(note: d['text'] as String),
    Kind.finish => j.copy(
      stage: Stage.finished,
      endedAt: c.at,
      signedBy: d['name'] as String,
      signature: strokesIn(d['signature'] as List),
    ),
    Kind.fail => j.copy(
      stage: Stage.failed,
      endedAt: c.at,
      reason: Reason.values.byName(d['reason'] as String),
    ),
    Kind.restock => j,
  };
  return Day(day.date, [...day.jobs]..[i] = next, van);
}

// What it costs --------------------------------------------------------------

/// The visit covers the first hour. After that, each half hour started.
const visit = 9500, halfHour = 3500;

int extraHalves(Duration d) =>
    d.inSeconds <= 3600 ? 0 : ((d.inSeconds - 3600) / 1800).ceil();

class Bill {
  Bill(Job j, Day day, DateTime now)
    : extra = extraHalves(
        (j.endedAt ?? now).difference(j.startedAt ?? j.endedAt ?? now),
      ),
      parts = [
        for (final MapEntry(key: id, value: n) in j.used.entries)
          if (day.part(id) case final p?) (p, n),
      ];

  final int extra;
  final List<(Part, int)> parts;

  int get time => extra * halfHour;
  int get total =>
      visit + time + parts.fold(0, (a, x) => a + x.$1.price * x.$2);
}
