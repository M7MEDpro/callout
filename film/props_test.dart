import 'dart:io';
import 'dart:ui' as ui;

import 'package:callout/core/buttons.dart';
import 'package:callout/core/tones.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// The app icon. `flutter test film/props_test.dart`
void main() {
  testWidgets('props', (t) async {
    for (final (name, w) in [('icon', 292.0), ('icon_front', 204.0)]) {
      await snap(
        t,
        'build/props/$name.png',
        const Size(512, 512),
        2,
        Center(
          child: SizedBox.square(
            dimension: w,
            child: Stack(
              children: [
                const Positioned.fill(child: CustomPaint(painter: Draw(_pad))),
                Positioned(
                  left: w * .13,
                  top: w * .10,
                  child: Tick(1, size: w * .66),
                ),
              ],
            ),
          ),
        ),
      );
    }
  });
}

/// A white sheet with its corner coming up, and the yellow one under it.
void _pad(Canvas c, Size s) {
  final w = s.width, r = Radius.circular(w * .07);
  final all = RRect.fromRectAndRadius(Offset.zero & s, r);
  c
    ..drawRRect(all, Paint()..color = Tones.canary)
    ..save()
    ..clipRRect(all);
  final a = Offset(w * .40, w), b = Offset(w, w * .52);
  c.drawPath(
    Path()..addPolygon([Offset.zero, Offset(w, 0), b, a, Offset(0, w)], true),
    Paint()..color = Tones.sheet,
  );
  // The corner, folded over the line from a to b.
  final n = (b - a) / (b - a).distance, v = Offset(w, w) - a;
  final over = a + n * (2 * (v.dx * n.dx + v.dy * n.dy)) - v;
  final flap = Path()
    ..moveTo(a.dx, a.dy)
    ..quadraticBezierTo(over.dx - w * .03, over.dy + w * .06, over.dx, over.dy)
    ..lineTo(b.dx, b.dy)
    ..close();
  c
    ..drawPath(
      flap.shift(Offset(-w * .012, w * .004)),
      Paint()
        ..color = const Color(0x551B2860)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .035),
    )
    ..drawPath(
      flap,
      Paint()
        ..shader = ui.Gradient.linear(
          over,
          (a + b) / 2,
          const [Color(0xFFFFFFFF), Color(0xFFDDE2EE), Color(0xFFA9B2CC)],
          const [0, .55, 1],
        ),
    )
    ..restore();
}

/// Paints one thing on nothing and keeps it as a transparent picture.
Future<void> snap(
  WidgetTester t,
  String path,
  Size size,
  double dpr,
  Widget child,
) async {
  final key = GlobalKey();
  t.view
    ..physicalSize = size * dpr
    ..devicePixelRatio = dpr;
  debugDisableShadows = false;
  await t.pumpWidget(
    RepaintBoundary(
      key: key,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox.fromSize(size: size, child: child),
        ),
      ),
    ),
  );
  await t.pump();
  await t.runAsync(() async {
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final png = await (await b.toImage(
      pixelRatio: dpr,
    )).toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}

class Draw extends CustomPainter {
  const Draw(this.f);
  final void Function(Canvas, Size) f;
  @override
  void paint(Canvas canvas, Size size) => f(canvas, size);
  @override
  bool shouldRepaint(Draw o) => true;
}
