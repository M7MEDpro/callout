import 'package:callout/job/signature.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rig.dart';
import 'stage.dart';

/// Only these shots, comma separated. All of them if empty.
const _only = String.fromEnvironment('SHOTS');

/// The shots the promo is cut from. `flutter test film/footage_test.dart`
void main() {
  testWidgets('footage', (t) async {
    await Rig.loadFont(
      'AtkinsonHyperlegibleNext',
      'assets/fonts/AtkinsonHyperlegibleNext.ttf',
    );
    final d = Desk(t);
    final r = Rig(t, 'build/footage', dpr: 2.5);
    Future<void> shot(String name, Future<void> Function() f) async {
      final on = _only.isEmpty || _only.split(',').contains(name);
      if (on) await r.roll(name);
      await f();
      if (on) await r.cut();
    }

    /// Scrolls there by hand, so the page moves the way it does on a phone.
    Future<void> see(Finder f, double top, [double s = .7]) async {
      final p = Scrollable.of(t.element(f)).position;
      final by = t.getTopLeft(f).dy - top;
      p.animateTo(
        (p.pixels + by).clamp(0, p.maxScrollExtent),
        duration: Duration(milliseconds: (s * 1000).round()),
        curve: Curves.easeInOutCubic,
      );
      await r.hold(s + .05);
    }

    await r.mount(d.app());
    await r.hold(.1);
    await develop(t);
    await shot('today', () => r.hold(2));
    await shot('open', () async {
      await r.tap(find.text('Open the job'));
      await r.hold(1.3);
    });
    await shot('start', () async {
      await r.tap(find.text('Start the job'));
      await r.hold(1.6);
    });
    d.skip = const Duration(minutes: 74);
    d.office.signal = false;
    await r.hold(1);
    await see(find.text('Checks'), 150);
    await shot('checks', () async {
      await r.hold(.2);
      for (final c in [
        'Power off and locked',
        'Coils cleaned',
        'Fan and belt checked',
        'Pressure read',
        'Running at temperature',
      ]) {
        await r.tap(find.text(c), after: .33);
      }
      await r.hold(.7);
    });
    await see(find.text('Photos'), 150);
    await shot('photo', () async {
      await r.tap(find.bySemanticsLabel('Take the before photo'), after: .55);
      await r.tap(find.text('Demo: use a sample photo'));
      await r.hold(1.7);
    });
    await t.tap(find.bySemanticsLabel('Take the after photo'));
    await r.hold(.6);
    await t.tap(find.text('Demo: use a sample photo'));
    await r.hold(2.4);
    await see(find.text('Photos'), 150, .3);
    final wipe = t.getRect(find.bySemanticsLabel(RegExp('Before and after')));
    await shot('wipe', () async {
      Offset at(double x) =>
          Offset(wipe.left + wipe.width * x, wipe.center.dy + 20);
      await r.hold(.2);
      await r.drag((p) => at(.5 + .4 * p), .7);
      await r.drag((p) => at(.9 - .8 * p), 1.1);
      await r.drag((p) => at(.1 + .4 * p), .7);
      await r.hold(.4);
    });
    await see(find.text('Take a part from the van'), 420);
    await shot('part', () async {
      await r.tap(find.text('Take a part from the van'), after: .6);
      await r.tap(find.text('Run capacitor'), after: 1.2);
    });
    await t.enterText(
      find.byType(TextField).last,
      'Capacitor was swollen. Changed it and cleared leaves out of the fan.',
    );
    await r.hold(1);
    await t.tap(find.text('Get it signed'));
    await r.hold(1);
    await t.enterText(find.byType(TextField).last, 'Dev Anand');
    FocusManager.instance.primaryFocus?.unfocus();
    await r.hold(.2);
    await shot('sign', () async {
      await r.hold(.15);
      final box = t.getRect(find.byType(SignBox));
      for (final s in devAnand) {
        final pen = Path()..moveTo(s.first.dx, s.first.dy);
        for (var i = 1; i < s.length - 1; i++) {
          final m = (s[i] + s[i + 1]) / 2;
          pen.quadraticBezierTo(s[i].dx, s[i].dy, m.dx, m.dy);
        }
        pen.lineTo(s.last.dx, s.last.dy);
        final run = pen.computeMetrics().single;
        Offset at(double p) =>
            box.topLeft +
            run.getTangentForOffset(run.length * p)!.position * box.width;
        await r.drag(at, .1 + run.length * .42, curve: Curves.easeInOut);
        await r.hold(.03);
      }
      await r.hold(.4);
    });
    await shot('peel', () async {
      await r.hold(.1);
      await r.tap(find.text('Tear it off'));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 900)),
      );
      await r.hold(2.6);
    });
    await shot('day', () async {
      await r.tap(find.text('Back to the day'));
      await r.hold(2);
    });
    await t.tap(find.textContaining('No signal'));
    await r.hold(.8);
    await shot('signal', () async {
      await r.hold(.3);
      await r.tap(find.text('Demo: get it back'));
      await r.hold(4.2);
    });
    await t.tapAt(const Offset(200, 60));
    await r.hold(3);
    await t.tap(find.text('The van'));
    await r.hold(1);
    await shot('van', () async {
      await r.hold(.4);
      await r.tap(find.text('I’ve got them'));
      await r.hold(1.8);
    });
    final e = t.takeException();
    r.strike();
    expect(e, isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
