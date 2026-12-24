import 'package:callout/app.dart';
import 'package:callout/data/demo_remote.dart';
import 'package:callout/data/remote.dart';
import 'package:callout/state/book.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Half past ten on a Friday, on whatever clock the test is running.
class Desk {
  Desk(this.t, {this.at});
  final WidgetTester t;
  final DateTime? at;

  late final _zero = t.binding.clock.now();
  Duration skip = Duration.zero;
  DateTime now() => (at ?? DateTime(2027, 5, 14, 10, 34))
      .add(skip)
      .add(t.binding.clock.now().difference(_zero));

  final shelf = MemoryShelf();
  late final office = DemoRemote(
    shelf,
    now: now,
    pace: const Duration(milliseconds: 380),
  );

  Widget app() {
    _zero;
    return ProviderScope(
      overrides: [
        shelfProvider.overrideWithValue(shelf),
        nowProvider.overrideWithValue(now),
        remoteProvider.overrideWithValue(office),
      ],
      child: const CalloutApp(),
    );
  }
}

/// Decodes the sample photos before the camera needs them.
Future<void> develop(WidgetTester t) => t.runAsync(() async {
  final c = t.element(find.byType(MaterialApp));
  for (final f in ['before', 'after']) {
    await precacheImage(AssetImage('assets/demo/$f.jpg'), c);
  }
});

/// A plausible signature, in units of the box's width.
const devAnand = [
  [Offset(.12, .09), Offset(.115, .20), Offset(.11, .30)],
  [
    Offset(.08, .10),
    Offset(.17, .07),
    Offset(.25, .12),
    Offset(.26, .21),
    Offset(.20, .29),
    Offset(.10, .31),
  ],
  [
    Offset(.30, .25),
    Offset(.35, .22),
    Offset(.35, .18),
    Offset(.31, .20),
    Offset(.31, .27),
    Offset(.36, .29),
    Offset(.40, .24),
    Offset(.41, .19),
    Offset(.44, .28),
    Offset(.49, .17),
    Offset(.53, .16),
  ],
  [
    Offset(.58, .30),
    Offset(.64, .17),
    Offset(.68, .06),
    Offset(.71, .18),
    Offset(.75, .30),
  ],
  [
    Offset(.60, .22),
    Offset(.68, .20),
    Offset(.76, .20),
    Offset(.80, .27),
    Offset(.81, .21),
    Offset(.85, .20),
    Offset(.86, .28),
    Offset(.93, .24),
  ],
];
