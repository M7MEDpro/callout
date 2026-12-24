import 'dart:ui';

enum Stage { waiting, started, finished, failed }

enum When { before, after }

enum Reason {
  nobody('Nobody was there'),
  part('Needs a part I don’t have'),
  unsafe('It wasn’t safe');

  const Reason(this.label);
  final String label;
}

class Customer {
  const Customer(this.name, this.street, this.area, this.phone);
  final String name, street, area, phone;

  Map<String, dynamic> toJson() => {
    'name': name,
    'street': street,
    'area': area,
    'phone': phone,
  };
  factory Customer.of(Map j) => Customer(
    j['name'] as String,
    j['street'] as String,
    j['area'] as String,
    j['phone'] as String,
  );
}

class Check {
  const Check(this.id, this.label, {this.done = false});
  final String id, label;
  final bool done;
}

/// A part in the van. [keep] is how many there should be in the morning.
class Part {
  const Part(this.id, this.name, this.price, this.inVan, this.keep);
  final String id, name;
  final int price, inVan, keep;

  int get short => inVan < keep ? keep - inVan : 0;
  Part holding(int n) => Part(id, name, price, n, keep);
}

class Shot {
  const Shot(this.id, this.when, this.path);
  final String id;
  final When when;

  /// A file on this phone, a bundled picture, or a link to the office's copy.
  final String path;
}

/// Pen strokes, in a box one unit wide.
typedef Strokes = List<List<Offset>>;

class Job {
  const Job({
    required this.id,
    required this.number,
    required this.at,
    required this.customer,
    required this.problem,
    required this.unit,
    this.access = '',
    this.lastTime = '',
    this.checks = const [],
    this.stage = Stage.waiting,
    this.startedAt,
    this.endedAt,
    this.used = const {},
    this.shots = const [],
    this.note = '',
    this.signedBy = '',
    this.signature = const [],
    this.reason,
  });

  final String id;
  final int number;
  final DateTime at;
  final Customer customer;
  final String problem, unit, access, lastTime, note, signedBy;
  final List<Check> checks;
  final Stage stage;
  final DateTime? startedAt, endedAt;

  /// How many of each part went in, by part id.
  final Map<String, int> used;
  final List<Shot> shots;
  final Strokes signature;
  final Reason? reason;

  bool get over => stage == Stage.finished || stage == Stage.failed;
  Shot? shot(When w) => shots.where((s) => s.when == w).lastOrNull;

  Job copy({
    List<Check>? checks,
    Stage? stage,
    DateTime? startedAt,
    DateTime? endedAt,
    Map<String, int>? used,
    List<Shot>? shots,
    String? note,
    String? signedBy,
    Strokes? signature,
    Reason? reason,
  }) => Job(
    id: id,
    number: number,
    at: at,
    customer: customer,
    problem: problem,
    unit: unit,
    access: access,
    lastTime: lastTime,
    checks: checks ?? this.checks,
    stage: stage ?? this.stage,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt ?? this.endedAt,
    used: used ?? this.used,
    shots: shots ?? this.shots,
    note: note ?? this.note,
    signedBy: signedBy ?? this.signedBy,
    signature: signature ?? this.signature,
    reason: reason ?? this.reason,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'number': number,
    'at': at.toUtc().toIso8601String(),
    'customer': customer.toJson(),
    'problem': problem,
    'unit': unit,
    'access': access,
    'last_time': lastTime,
    'checks': [
      for (final c in checks) {'id': c.id, 'label': c.label, 'done': c.done},
    ],
    'stage': stage.name,
    'started_at': startedAt?.toUtc().toIso8601String(),
    'ended_at': endedAt?.toUtc().toIso8601String(),
    'used': used,
    'shots': [
      for (final s in shots) {'id': s.id, 'when': s.when.name, 'path': s.path},
    ],
    'note': note,
    'signed_by': signedBy,
    'signature': strokesOut(signature),
    'reason': reason?.name,
  };

  factory Job.of(Map j) => Job(
    id: j['id'] as String,
    number: j['number'] as int,
    at: DateTime.parse(j['at'] as String).toLocal(),
    customer: Customer.of(j['customer'] as Map),
    problem: j['problem'] as String,
    unit: j['unit'] as String,
    access: j['access'] as String,
    lastTime: j['last_time'] as String,
    checks: [
      for (final c in j['checks'] as List)
        Check(c['id'] as String, c['label'] as String, done: c['done'] as bool),
    ],
    stage: Stage.values.byName(j['stage'] as String),
    startedAt: _time(j['started_at']),
    endedAt: _time(j['ended_at']),
    used: {
      for (final MapEntry(:key, :value) in (j['used'] as Map).entries)
        key as String: value as int,
    },
    shots: [
      for (final s in j['shots'] as List)
        Shot(
          s['id'] as String,
          When.values.byName(s['when'] as String),
          s['path'] as String,
        ),
    ],
    note: j['note'] as String,
    signedBy: j['signed_by'] as String,
    signature: strokesIn(j['signature'] as List),
    reason: j['reason'] == null
        ? null
        : Reason.values.byName(j['reason'] as String),
  );
}

DateTime? _time(Object? s) =>
    s == null ? null : DateTime.parse(s as String).toLocal();

/// Whole thousandths, so a signature is a few hundred bytes and not kilobytes.
List<List<int>> strokesOut(Strokes s) => [
  for (final l in s)
    [
      for (final p in l) ...[(p.dx * 1000).round(), (p.dy * 1000).round()],
    ],
];
Strokes strokesIn(List l) => [
  for (final s in l.cast<List>())
    [
      for (var i = 0; i + 1 < s.length; i += 2)
        Offset((s[i] as num) / 1000, (s[i + 1] as num) / 1000),
    ],
];

class Day {
  const Day(this.date, this.jobs, this.van);
  final DateTime date;
  final List<Job> jobs;
  final List<Part> van;

  Job job(String id) => jobs.firstWhere((j) => j.id == id);
  Part? part(String id) => van.where((p) => p.id == id).firstOrNull;

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String().substring(0, 10),
    'jobs': [for (final j in jobs) j.toJson()],
    'van': [
      for (final p in van)
        {
          'id': p.id,
          'name': p.name,
          'price': p.price,
          'in_van': p.inVan,
          'keep': p.keep,
        },
    ],
  };
  factory Day.of(Map j) => Day(
    DateTime.parse(j['date'] as String),
    [for (final x in j['jobs'] as List) Job.of(x as Map)]
      ..sort((a, b) => a.at.compareTo(b.at)),
    [
      for (final p in j['van'] as List)
        Part(
          p['id'] as String,
          p['name'] as String,
          p['price'] as int,
          p['in_van'] as int,
          p['keep'] as int,
        ),
    ],
  );
}

/// "1 run capacitor and 2 metres of door seal"
String missing(List<Part> van) {
  final l = [
    for (final p in van)
      if (p.short > 0)
        switch (p.name.toLowerCase().split(', per ')) {
          [final name, final unit] =>
            '${p.short} $unit${p.short == 1 ? '' : 's'} of $name',
          final x => '${p.short} ${x.first}${p.short == 1 ? '' : 's'}',
        },
  ];
  return l.length < 2
      ? l.join()
      : '${l.take(l.length - 1).join(', ')} and ${l.last}';
}
