import 'package:callout/data/changes.dart';
import 'package:callout/data/demo_remote.dart';
import 'package:callout/data/models.dart';
import 'package:callout/data/outbox.dart';
import 'package:callout/data/remote.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime(2027, 5, 14, 10, 30);
Change c(Kind k, [Map<String, dynamic> d = const {}, String job = 'j2']) =>
    Change(k, job, d, at: now);

/// Takes the change, then loses the line before it can say so.
class Dropping implements Remote {
  Dropping(this.inner);
  final DemoRemote inner;
  int drops = 1;
  final got = <String>[];
  @override
  Future<Day> day() => inner.day();
  @override
  Future<void> send(Change c) async {
    await inner.send(c);
    got.add(c.id);
    if (drops-- > 0) throw const NoSignal();
  }
}

class Saying implements Remote {
  Saying(this.inner);
  final DemoRemote inner;
  @override
  Future<Day> day() => inner.day();
  @override
  Future<void> send(Change c) async => c.kind == Kind.part
      ? throw const Refused('The office shows fewer of that part in your van.')
      : inner.send(c);
}

void main() {
  late MemoryShelf shelf;
  late DemoRemote office;
  setUp(() {
    shelf = MemoryShelf();
    office = DemoRemote(shelf, now: () => now);
  });
  Future<Outbox> open([Remote? r]) async {
    final o = Outbox(r ?? office, shelf, retry: const Duration(days: 1));
    addTearDown(o.dispose);
    await o.sync();
    return o;
  }

  test(
    'work done without signal shows at once and goes out later, in order',
    () async {
      final o = await open();
      office.signal = false;
      await o.add(c(Kind.start));
      await o.add(c(Kind.part, {'part': 'cap', 'count': 2}));
      await o.add(c(Kind.note, {'text': 'Capacitor was swollen'}));
      await o.sync();
      expect(o.online, isFalse);
      expect(o.waiting, 3);
      expect(o.day!.job('j2').stage, Stage.started);
      expect(o.day!.part('cap')!.inVan, 1);

      office.signal = true;
      await o.sync();
      expect(o.waiting, 0);
      expect(o.online, isTrue);
      final there = (await office.day()).job('j2');
      expect(there.note, 'Capacitor was swollen');
      expect(there.used, {'cap': 2});
    },
  );

  test('closing the app without signal loses nothing', () async {
    final o = await open();
    office.signal = false;
    await o.add(c(Kind.start));
    await o.add(c(Kind.check, {'check': 'j2-0', 'done': true}));
    final again = await open();
    expect(again.waiting, 2);
    expect(again.day!.job('j2').checks.first.done, isTrue);
  });

  test(
    'a change that arrived but wasn’t confirmed is sent again and counts once',
    () async {
      final r = Dropping(office);
      final o = await open(r);
      await o.add(c(Kind.start));
      await o.sync();
      expect(o.waiting, 1);
      await o.add(c(Kind.part, {'part': 'cap', 'count': 1}));
      await o.sync();
      expect(o.waiting, 0);
      expect(r.got.toSet().length, 2);
      expect(r.got.length, 3);
      expect(o.day!.part('cap')!.inVan, 2);
    },
  );

  test(
    'a no from the office is said once, undone, and doesn’t block the rest',
    () async {
      final o = await open(Saying(office));
      await o.add(c(Kind.start));
      await o.add(c(Kind.part, {'part': 'cap', 'count': 1}));
      await o.add(c(Kind.note, {'text': 'Done'}));
      while (o.waiting > 0) {
        await o.sync();
      }
      await o.sync();
      expect(o.refusal, contains('fewer'));
      expect(o.day!.job('j2').used, isEmpty);
      expect(o.day!.job('j2').note, 'Done');
    },
  );

  test('parts go back to the van when taken off the job', () {
    var d = Day.of(office.dayNow.toJson());
    d = apply(d, c(Kind.start));
    d = apply(d, c(Kind.part, {'part': 'gas', 'count': 3}));
    expect(d.part('gas')!.inVan, 6);
    d = apply(d, c(Kind.part, {'part': 'gas', 'count': 0}));
    expect(d.part('gas')!.inVan, 9);
    expect(d.job('j2').used, isEmpty);
    expect(apply(d, c(Kind.restock, {}, '')).part('seal')!.inVan, 5);
  });

  test('a finished job can’t be changed', () {
    final d = office.dayNow;
    expect(apply(d, c(Kind.note, {'text': 'x'}, 'j1')).job('j1').note, '');
  });

  test('the first hour is in the visit, then each half hour started', () {
    expect(
      [0, 3600, 3601, 5400, 5401].map((s) => extraHalves(Duration(seconds: s))),
      [0, 0, 1, 1, 2],
    );
    final d = office.dayNow;
    expect(Bill(d.job('j1'), d, now).total, 9500 + 2 * 2200);
  });

  test('everything survives being written down', () {
    var d = apply(office.dayNow, c(Kind.start));
    d = apply(
      d,
      c(Kind.shot, {'shot': 's', 'when': 'before', 'path': '/a.jpg'}),
    );
    d = apply(
      d,
      c(Kind.finish, {
        'name': 'Dev',
        'signature': strokesOut([
          [const Offset(.1, .2), const Offset(.35, .4)],
        ]),
      }),
    );
    final back = Day.of(d.toJson());
    expect(back.toJson(), d.toJson());
    expect(back.job('j2').signature.single.last, const Offset(.35, .4));
    expect(back.job('j2').shot(When.before)!.path, '/a.jpg');
  });

  test('ids are proper uuids', () {
    final ids = {for (var i = 0; i < 200; i++) newId()};
    expect(ids.length, 200);
    expect(
      ids.every(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ).hasMatch,
      ),
      isTrue,
    );
  });
}
