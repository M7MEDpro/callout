import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Films the real app frame by frame on the test clock: every frame is exactly
/// 1/60 s apart no matter how long it takes to draw, so nothing ever drops.
class Rig {
  Rig(this.tester, this.out, {this.dpr = 3});

  static const size = Size(390, 844);
  static const _frame = Duration(microseconds: 16667);

  final WidgetTester tester;
  final String out;
  final double dpr;
  final _key = GlobalKey();
  final _touch = ValueNotifier<Offset?>(null);
  Process? _ffmpeg;
  int frames = 0;

  static Future<void> loadFont(String family, String path) async {
    final bytes = File(path).readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }

  Future<void> mount(Widget app) async {
    tester.view
      ..physicalSize = size * dpr
      ..devicePixelRatio = dpr
      ..padding = FakeViewPadding(top: 54 * dpr, bottom: 26 * dpr)
      ..viewPadding = FakeViewPadding(top: 54 * dpr, bottom: 26 * dpr);
    addTearDown(tester.view.reset);
    debugDisableShadows = false;
    await tester.pumpWidget(
      RepaintBoundary(
        key: _key,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              app,
              Positioned.fill(
                child: IgnorePointer(
                  child: ValueListenableBuilder(
                    valueListenable: _touch,
                    builder: (_, at, _) => _Finger(at),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Restores the painting flags the test binding insists on.
  void strike() => debugDisableShadows = true;

  Future<ui.Image> _grab() {
    final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    return b.toImage(pixelRatio: dpr);
  }

  Future<void> still(String name) => tester.runAsync(() async {
    final img = await _grab();
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
    img.dispose();
  });

  Future<void> roll(String name) => tester.runAsync(() async {
    Directory(out).createSync(recursive: true);
    final w = (size.width * dpr).round(), h = (size.height * dpr).round();
    _ffmpeg = await Process.start('ffmpeg', [
      '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba', //
      '-s', '${w}x$h', '-r', '60', '-i', '-', //
      '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '12', //
      '-g',
      '15',
      '-pix_fmt',
      'yuv420p',
      '-vf',
      'crop=trunc(iw/2)*2:trunc(ih/2)*2',
      '$out/$name.mp4',
    ]);
    _ffmpeg!.stderr
        .transform(const SystemEncoding().decoder)
        .listen(stderr.write);
  });

  Future<void> cut() async {
    await tester.runAsync(() async {
      await _ffmpeg!.stdin.flush();
      await _ffmpeg!.stdin.close();
      await _ffmpeg!.exitCode;
    });
    _ffmpeg = null;
  }

  Future<void> frame() async {
    await tester.pump(_frame);
    if (_ffmpeg == null) return;
    frames++;
    await tester.runAsync(() async {
      final img = await _grab();
      final raw = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      _ffmpeg!.stdin.add(raw!.buffer.asUint8List());
      img.dispose();
      if (frames % 8 == 0) await _ffmpeg!.stdin.flush();
    });
  }

  Future<void> hold(double seconds) async {
    for (var i = 0; i < (seconds * 60).round(); i++) {
      await frame();
    }
  }

  /// A human tap: finger lands, dwells, lifts.
  Future<void> tap(Finder f, {double after = 0}) async {
    final at = tester.getCenter(f);
    _touch.value = at;
    final g = await tester.startGesture(at);
    await hold(0.1);
    await g.up();
    _touch.value = null;
    await hold(after);
  }

  /// Drags along [path] (0..1 to screen position) with an eased hand.
  Future<void> drag(
    Offset Function(double) path,
    double seconds, {
    Curve curve = Curves.easeInOutCubic,
    double cutAt = 1,
  }) async {
    final g = await tester.startGesture(path(0));
    _touch.value = path(0);
    await hold(0.06);
    final n = (seconds * 60 * cutAt).round();
    final total = (seconds * 60).round();
    var clock = Duration.zero;
    for (var i = 1; i <= n; i++) {
      final p = path(curve.transform(i / total));
      clock += _frame;
      _touch.value = p;
      await g.moveTo(p, timeStamp: clock);
      await frame();
    }
    await g.up(timeStamp: clock);
    _touch.value = null;
  }

  Future<void> type(Finder f, String text, {double each = 0.07}) async {
    for (var i = 1; i <= text.length; i++) {
      await tester.enterText(f, text.substring(0, i));
      await hold(each);
    }
  }
}

class _Finger extends StatefulWidget {
  const _Finger(this.at);

  final Offset? at;

  @override
  State<_Finger> createState() => _FingerState();
}

class _FingerState extends State<_Finger> {
  Offset _last = Offset.zero;

  @override
  Widget build(BuildContext context) {
    if (widget.at != null) _last = widget.at!;
    final on = widget.at != null;
    return Stack(
      children: [
        Positioned(
          left: _last.dx - 23,
          top: _last.dy - 23,
          child: AnimatedScale(
            scale: on ? 1 : 1.35,
            duration: const Duration(milliseconds: 160),
            child: AnimatedOpacity(
              opacity: on ? 1 : 0,
              duration: const Duration(milliseconds: 160),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x59FFFFFF),
                  border: Border.all(
                    color: const Color(0x66000000),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
