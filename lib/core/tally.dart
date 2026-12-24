import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'motion.dart';
import 'tones.dart';

/// A count kept the way people keep one on a clipboard: four strokes and one
/// across. Marks that ought to be there and aren't are only pencilled in.
class Tally extends StatelessWidget {
  const Tally(this.n, {super.key, this.of = 0});

  final int n, of;

  @override
  Widget build(BuildContext context) {
    final all = math.max(n, of);
    return Semantics(
      label: '$n',
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: n.toDouble()),
        duration: reduceMotion(context)
            ? Duration.zero
            : Duration(milliseconds: 260 + 130 * all.clamp(0, 6)),
        curve: Curves.easeInOut,
        builder: (_, v, _) => CustomPaint(
          size: Size(_Marks.width(all), 28),
          painter: _Marks(v, all),
        ),
      ),
    );
  }
}

class _Marks extends CustomPainter {
  _Marks(this.v, this.all);
  final double v;
  final int all;

  static const _gap = 8.0, _group = 47.0;

  static double width(int n) {
    if (n == 0) return 4;
    final last = (n - 1) % 5;
    return (n - 1) ~/ 5 * _group + (last == 4 ? 36 : last * _gap + 6);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    void stroke(int i, double t) {
      final x = i ~/ 5 * _group, k = i % 5;
      // Nobody draws the same line twice.
      final w = math.sin(i * 12.9) * 1.3, y = math.cos(i * 7.3) * 1.2;
      final (a, b) = k == 4
          ? (Offset(x - 4, h * .74 + y), Offset(x + 31, h * .24 + w))
          : (
              Offset(x + 3 + k * _gap + w * .6, 2 + y.abs()),
              Offset(x + 3 + k * _gap - w * .5, h - 2 + y * .5),
            );
      canvas.drawLine(a, Offset.lerp(a, b, t)!, pen);
    }

    pen
      ..color = Tones.rule
      ..strokeWidth = 2.6;
    for (var i = v.floor(); i < all; i++) {
      stroke(i, 1);
    }
    pen
      ..color = Tones.carbon
      ..strokeWidth = 3;
    for (var i = 0; i < v; i++) {
      stroke(i, (v - i).clamp(0, 1));
    }
  }

  @override
  bool shouldRepaint(_Marks o) => o.v != v || o.all != all;
}
