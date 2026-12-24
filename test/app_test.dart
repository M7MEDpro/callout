import 'dart:io';

import 'package:callout/app.dart';
import 'package:callout/core/buttons.dart';
import 'package:callout/data/demo_remote.dart';
import 'package:callout/data/models.dart';
import 'package:callout/data/remote.dart';
import 'package:callout/job/signature.dart';
import 'package:callout/state/book.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The real letters, or every width here would be wrong.
  setUpAll(() async {
    final f = File(
      'assets/fonts/AtkinsonHyperlegibleNext.ttf',
    ).readAsBytesSync();
    await (FontLoader(
      'AtkinsonHyperlegibleNext',
    )..addFont(Future.value(ByteData.sublistView(f)))).load();
  });

  // Things further down the page are built but not on screen yet.
  Finder text(String s) => find.text(s, skipOffstage: false);
  Finder label(String s) => find.bySemanticsLabel(s, skipOffstage: false);

  late DemoRemote office;

  Future<void> open(
    WidgetTester t, {
    Size size = const Size(390, 844),
    double scale = 1,
    bool calm = false,
  }) async {
    t.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    t.platformDispatcher
      ..textScaleFactorTestValue = scale
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        disableAnimations: calm,
      );
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    final shelf = MemoryShelf();
    var now = DateTime(2027, 5, 14, 10, 34);
    office = DemoRemote(shelf, now: () => now);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          shelfProvider.overrideWithValue(shelf),
          remoteProvider.overrideWithValue(office),
          nowProvider.overrideWithValue(
            () => now = now.add(const Duration(seconds: 1)),
          ),
        ],
        child: const CalloutApp(),
      ),
    );
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pump();
    await t.tap(f);
    await t.pump();
    // One for the change to arrive, the rest for what it sets moving.
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  }

  /// Does the second job of the day all the way to the yellow copy.
  Future<void> work(WidgetTester t) async {
    await tap(t, text('Open the job'));
    await tap(t, text('Start the job'));
    for (final c in [
      'Power off and locked',
      'Coils cleaned',
      'Fan and belt checked',
      'Pressure read',
      'Running at temperature',
    ]) {
      await tap(t, text(c));
    }
    await tap(t, label('Take the before photo'));
    await tap(t, text('Demo: use a sample photo'));
    await tap(t, label('Take the after photo'));
    await tap(t, text('Demo: use a sample photo'));
    await tap(t, text('Take a part from the van'));
    await tap(t, text('Run capacitor'));
    await tap(t, label('One more Run capacitor'));
    await tap(t, text('Get it signed'));
    expect(
      t.widget<BigButton>(find.widgetWithText(BigButton, 'Tear it off')).onTap,
      isNull,
      reason: 'nothing is signed yet',
    );
    await t.enterText(find.byType(TextField).last, 'Dev Anand');
    await t.pump();
    await t.ensureVisible(find.byType(SignBox));
    await t.pump();
    final box = t.getRect(find.byType(SignBox));
    await t.tapAt(box.center);
    await t.pump();
    expect(
      t.widget<BigButton>(find.widgetWithText(BigButton, 'Tear it off')).onTap,
      isNull,
      reason: 'a stray tap isn’t a signature',
    );
    await t.dragFrom(
      box.centerLeft + const Offset(30, 0),
      const Offset(160, 20),
    );
    await t.pump();
    await t.runAsync(() async {
      await t.tap(find.text('Tear it off'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Signed by Dev Anand'), findsOne);
    await tap(t, text('Back to the day'));
  }

  testWidgets('no part of a quick signature is lost', (t) async {
    var got = <List<Offset>>[];
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 300,
            child: StatefulBuilder(
              builder: (_, set) =>
                  SignBox(strokes: got, onChange: (s) => set(() => got = s)),
            ),
          ),
        ),
      ),
    );
    final at = t.getRect(find.byType(SignBox)).centerLeft;
    // Five reports of the finger inside one frame.
    final g = await t.startGesture(at + const Offset(20, 0));
    for (var i = 1; i <= 5; i++) {
      await g.moveTo(at + Offset(20 + i * 20, i.isEven ? 10 : -10));
    }
    await g.up();
    await t.pump();
    expect(got.single, hasLength(6));
  });

  testWidgets('a job from start to signature', (t) async {
    await open(t);
    await work(t);
    final j = office.dayNow.job('j2');
    expect(j.stage, Stage.finished);
    expect(j.signedBy, 'Dev Anand');
    expect(j.used, {'cap': 2});
    expect(j.shots.length, 2);
    expect(find.text('Harlow Dental'), findsWidgets);
    await close(t);
  });

  for (final (name, size, scale, calm) in [
    ('the largest text', const Size(390, 844), 2.0, false),
    ('a small old phone', const Size(320, 568), 1.0, false),
    ('large text on a small phone', const Size(340, 640), 1.6, false),
    ('animations turned off', const Size(390, 844), 1.0, true),
  ]) {
    testWidgets('fits with $name', (t) async {
      await open(t, size: size, scale: scale, calm: calm);
      await work(t);
      await tap(t, text('The van'));
      await tap(t, text('I’ve got them'));
      expect(office.dayNow.van.every((p) => p.short == 0), isTrue);
      expect(t.takeException(), isNull);
      await close(t);
    });
  }

  testWidgets('Back closes one thing at a time', (t) async {
    await open(t);
    Future<void> back() async {
      await t.binding.handlePopRoute();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
    }

    await tap(t, text('Open the job'));
    await tap(t, text('I can’t do this job'));
    await back();
    expect(find.text('What stopped it?'), findsNothing);
    expect(find.text('Start the job'), findsOne);
    await back();
    expect(find.text('Open the job'), findsOne);
    await tap(t, text('The van'));
    expect(find.text('I’ve got them'), findsOne);
    await back();
    expect(find.text('Open the job'), findsOne);
    await close(t);
  });

  testWidgets('a job left with checks undone can’t be signed', (t) async {
    await open(t);
    await tap(t, text('Open the job'));
    await tap(t, text('Start the job'));
    await tap(t, text('5 checks left'));
    expect(find.text('Tear it off'), findsNothing);
    await close(t);
  });

  testWidgets('a note is kept when you leave straight after typing', (t) async {
    await open(t);
    await tap(t, text('Open the job'));
    await tap(t, text('Start the job'));
    await t.enterText(
      find.byType(TextField, skipOffstage: false),
      'Belt is worn',
    );
    await t.pump(const Duration(milliseconds: 50));
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(office.dayNow.job('j2').note, 'Belt is worn');
    await close(t);
  });
}
