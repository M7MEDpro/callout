import 'dart:convert';

import 'changes.dart';
import 'models.dart';
import 'remote.dart';

/// An office that lives on the phone, with a switch for the signal.
class DemoRemote implements Remote {
  DemoRemote(this._shelf, {DateTime Function()? now, this.pace = Duration.zero})
    : _now = now ?? DateTime.now {
    try {
      final d = Day.of(jsonDecode(_shelf.read(_key)!) as Map);
      _day = _same(d.date) ? d : _seed();
    } on Object {
      _day = _seed();
    }
  }

  static const _key = 'demo-office';
  final Shelf _shelf;
  final DateTime Function() _now;
  late Day _day;
  final _had = <String>{};

  /// How long each change takes to go out, so you can see it happen.
  final Duration pace;
  bool signal = true;

  /// The day as the office has it, without asking over the air.
  Day get dayNow => _day;

  bool _same(DateTime d) {
    final n = _now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  @override
  Future<Day> day() async {
    if (!signal) throw const NoSignal();
    if (!_same(_day.date)) _day = _seed();
    return _day;
  }

  @override
  Future<void> send(Change c) async {
    if (pace > Duration.zero) await Future<void>.delayed(pace);
    if (!signal) throw const NoSignal();
    if (!_had.add(c.id)) return;
    _day = apply(_day, c);
    await _shelf.write(_key, jsonEncode(_day.toJson()));
  }

  Day _seed() {
    final n = _now();
    final today = DateTime(n.year, n.month, n.day);
    DateTime at(int h, [int m = 0]) =>
        today.add(Duration(hours: h, minutes: m));
    List<Check> checks(String id, List<String> l) => [
      for (final (i, x) in l.indexed) Check('$id-$i', x),
    ];
    const cooling = [
      'Power off and locked',
      'Coils cleaned',
      'Fan and belt checked',
      'Pressure read',
      'Running at temperature',
    ];
    return Day(
      today,
      [
        Job(
          id: 'j1',
          number: 2071,
          at: at(8, 30),
          customer: const Customer(
            'Alma Bakery',
            '12 Orchard Street',
            'Old Town',
            '+15550100101',
          ),
          problem: 'Display fridge won’t hold 4°',
          unit: 'Upright display, two doors',
          lastTime: 'New thermostat in March',
          checks: [
            for (final c in checks('j1', cooling))
              Check(c.id, c.label, done: true),
          ],
          stage: Stage.finished,
          startedAt: at(8, 34),
          endedAt: at(9, 21),
          used: const {'seal': 2},
          signedBy: 'Alma Reyes',
          signature: _scrawl,
        ),
        Job(
          id: 'j2',
          number: 2072,
          at: at(10, 30),
          customer: const Customer(
            'Kestrel Coffee',
            '402 Alder Row',
            'Riverside',
            '+15550100102',
          ),
          problem: 'Air conditioner blows warm',
          unit: 'Roof unit, 5 ton',
          access: 'Ask for Dev. The ladder is behind the bar.',
          lastTime: 'Yearly service in June, all fine',
          checks: checks('j2', cooling),
        ),
        Job(
          id: 'j3',
          number: 2073,
          at: at(12, 30),
          customer: const Customer(
            'Harlow Dental',
            '18 Mercer Street',
            'Centre',
            '+15550100103',
          ),
          problem: 'Compressor room too hot',
          unit: 'Wall split, 2 ton',
          access: 'Second floor. Patients until one, keep it quiet.',
          lastTime: 'Fitted new two years ago',
          checks: checks('j3', cooling),
        ),
        Job(
          id: 'j4',
          number: 2074,
          at: at(14, 30),
          customer: const Customer(
            'Northside Vets',
            '1190 Lombard Avenue',
            'Northside',
            '+15550100104',
          ),
          problem: 'Medicine fridge alarm',
          unit: 'Lab fridge, 130 litres',
          lastTime: 'First visit',
          checks: checks('j4', [
            'Medicine moved to a cold box',
            'Door and seal checked',
            'Probe checked against mine',
            'Running at temperature',
          ]),
        ),
        Job(
          id: 'j5',
          number: 2075,
          at: at(16),
          customer: const Customer(
            'Marlow Books',
            '33 Quay Street',
            'Harbour',
            '+15550100105',
          ),
          problem: 'Yearly service',
          unit: 'Two wall splits',
          lastTime: 'Same time last year',
          checks: checks('j5', ['Filters washed', ...cooling.skip(1)]),
        ),
      ],
      const [
        Part('cap', 'Run capacitor', 2800, 3, 3),
        Part('motor', 'Fan motor', 14500, 1, 1),
        Part('belt', 'Fan belt', 1900, 4, 3),
        Part('filter', 'Air filter', 1600, 6, 6),
        Part('gas', 'Refrigerant, per pound', 4200, 9, 6),
        Part('seal', 'Door seal, per metre', 2200, 3, 5),
        Part('thermo', 'Thermostat', 7600, 2, 2),
      ],
    );
  }
}

/// Somebody's name, written quickly.
final Strokes _scrawl = strokesIn([
  [90, 260, 130, 120, 170, 60, 190, 130, 200, 260],
  [120, 190, 210, 180],
  [
    250,
    60,
    240,
    160,
    250,
    250,
    280,
    230,
    310,
    180,
    330,
    250,
    360,
    180,
    380,
    250,
    410,
    180,
    440,
    250,
    480,
    230,
    500,
    180,
    480,
    250,
    520,
    250,
  ],
  [
    600,
    270,
    610,
    80,
    680,
    70,
    700,
    120,
    620,
    160,
    720,
    270,
    780,
    200,
    760,
    180,
    750,
    240,
    800,
    250,
    840,
    190,
    870,
    260,
    930,
    170,
  ],
]);
