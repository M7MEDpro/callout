import 'package:callout/job/photos.dart';
import 'package:callout/job/signature.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rig.dart';
import 'stage.dart';

void main() {
  testWidgets('a job, start to finish', (t) async {
    await Rig.loadFont(
      'AtkinsonHyperlegibleNext',
      'assets/fonts/AtkinsonHyperlegibleNext.ttf',
    );
    final d = Desk(t);
    final r = Rig(t, 'build/film', dpr: 2);
    await r.mount(d.app());
    await r.hold(.1);
    await develop(t);
    await r.hold(1);
    await r.still('00_today');
    await t.tap(find.text('Open the job'));
    await r.hold(.2);
    await r.still('01_opening');
    await r.hold(.8);
    await r.still('02_waiting');
    await t.tap(find.text('Start the job'));
    await r.hold(.3);
    await r.still('03_starting');
    await r.hold(1);
    d.skip = const Duration(minutes: 74);
    d.office.signal = false;
    await r.hold(1.2);
    await r.still('04_started');
    Future<void> see(Finder f, [double at = .3]) async {
      await t.runAsync(() async {});
      Scrollable.ensureVisible(t.element(f), alignment: at);
      await r.hold(.1);
    }

    await see(find.text('Checks'), 0);
    for (final (i, c) in [
      'Power off and locked',
      'Coils cleaned',
      'Fan and belt checked',
    ].indexed) {
      await t.tap(find.text(c));
      await r.hold(i == 2 ? .16 : .3);
    }
    await r.still('05_checks');
    for (final c in ['Pressure read', 'Running at temperature']) {
      await t.tap(find.text(c));
      await r.hold(.2);
    }
    await see(find.text('Photos'), 0);
    await t.tap(find.bySemanticsLabel('Take the before photo'));
    await r.hold(.8);
    await r.still('06_camera');
    await t.tap(find.text('Demo: use a sample photo'));
    await r.hold(.72);
    await r.still('07_developing');
    await r.hold(1);
    await t.tap(find.bySemanticsLabel('Take the after photo'));
    await r.hold(.8);
    await t.tap(find.text('Demo: use a sample photo'));
    await r.hold(2.4);
    expect(find.byType(Wipe), findsOne);
    await see(find.text('Photos'), 0);
    await r.still('08_wipe');
    await see(find.text('Parts'), 0);
    await t.tap(find.text('Take a part from the van'));
    await r.hold(.8);
    await r.still('09_van');
    await t.tap(find.text('Run capacitor'));
    await r.hold(.6);
    await t.tap(find.text('Take another part'));
    await r.hold(.6);
    await t.tap(find.text('Refrigerant, per pound'));
    await r.hold(.6);
    await see(find.bySemanticsLabel('One more Refrigerant, per pound'), .5);
    await t.tap(find.bySemanticsLabel('One more Refrigerant, per pound'));
    await r.hold(.5);
    await t.enterText(
      find.byType(TextField).last,
      'Capacitor was swollen. Changed it, topped up the gas, cleared leaves out of the fan.',
    );
    await r.hold(1);
    await see(find.text('Parts'), .05);
    await r.still('10_parts');
    await t.tap(find.text('Get it signed'));
    await r.hold(1);
    await r.still('11_sign');
    await t.enterText(find.byType(TextField).last, 'Dev Anand');
    FocusManager.instance.primaryFocus?.unfocus();
    await r.hold(.2);
    final box = t.getRect(find.byType(SignBox));
    for (final s in devAnand) {
      final g = await t.startGesture(box.topLeft + s.first * box.width);
      for (final p in s.skip(1)) {
        await g.moveTo(box.topLeft + p * box.width);
        await r.frame();
      }
      await g.up();
    }
    await r.hold(.3);
    await r.still('12_signed');
    await t.tap(find.text('Tear it off'));
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await r.hold(.1);
    for (final i in [0, 1, 2, 3]) {
      await r.hold(.28);
      await r.still('13_peel$i');
    }
    await r.hold(1);
    await r.still('14_copy');
    await t.tap(find.text('Back to the day'));
    await r.hold(1.4);
    await r.still('15_day');
    await t.tap(find.textContaining('No signal'));
    await r.hold(.8);
    await r.still('16_signal');
    await t.tap(find.text('Demo: get it back'));
    await r.hold(.6);
    await r.still('17_sending');
    await t.tapAt(const Offset(200, 60));
    await r.hold(6);
    await t.tap(find.text('The van'));
    await r.hold(1);
    await r.still('18_van');
    await t.tap(find.text('I’ve got them'));
    await r.hold(.5);
    await r.still('19_restock');
    await r.hold(1.5);
    await t.tap(find.text('Today'));
    await r.hold(1);
    for (final n in ['Harlow', 'Northside', 'Marlow']) {
      await t.tap(find.text('Open the job'));
      await r.hold(1);
      expect(find.textContaining(n), findsWidgets);
      await t.ensureVisible(find.text('I can’t do this job'));
      await t.tap(find.text('I can’t do this job'));
      await r.hold(.8);
      if (n == 'Harlow') await r.still('20_reason');
      await t.tap(find.text('Nobody was there'));
      await r.hold(1.6);
    }
    await r.still('21_done');
    final e = t.takeException();
    r.strike();
    expect(e, isNull, reason: e is FlutterError ? e.toStringDeep() : null);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  });
}
