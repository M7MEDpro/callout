import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/tones.dart';
import '../data/models.dart';

/// A box to sign in. Strokes are kept in units of its width.
class SignBox extends StatefulWidget {
  const SignBox({super.key, required this.strokes, required this.onChange});

  final Strokes strokes;
  final ValueChanged<Strokes> onChange;

  @override
  State<SignBox> createState() => _SignBoxState();
}

class _SignBoxState extends State<SignBox> {
  // A screen reports a finger several times a frame. Adding to what was last
  // built would keep only one of them.
  late Strokes strokes = widget.strokes;

  @override
  void didUpdateWidget(SignBox old) {
    super.didUpdateWidget(old);
    strokes = widget.strokes;
  }

  void onChange(Strokes s) => widget.onChange(strokes = s);

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1 / Penned.ratio,
    child: LayoutBuilder(
      builder: (_, box) {
        final w = box.maxWidth, h = box.maxHeight;
        Offset at(Offset p) =>
            Offset(p.dx.clamp(0, w) / w, p.dy.clamp(0, h) / w);
        return Semantics(
          label: strokes.isEmpty ? 'Sign here' : 'Signed',
          // Claims the finger at once, or the page would scroll under the pen.
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: {
              EagerGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                    EagerGestureRecognizer.new,
                    (_) {},
                  ),
            },
            child: Listener(
              onPointerDown: (e) {
                HapticFeedback.selectionClick();
                onChange([
                  ...strokes,
                  [at(e.localPosition)],
                ]);
              },
              onPointerMove: (e) {
                if (strokes.isEmpty) return;
                final p = at(e.localPosition);
                if ((p - strokes.last.last).distance < .006) return;
                onChange([
                  ...strokes.take(strokes.length - 1),
                  [...strokes.last, p],
                ]);
              },
              child: Penned(strokes),
            ),
          ),
        );
      },
    ),
  );
}

class Penned extends StatelessWidget {
  const Penned(
    this.strokes, {
    super.key,
    this.color = Tones.carbon,
    this.soft = 0,
  });

  static const ratio = .345;
  final Strokes strokes;
  final Color color;

  /// How much the pressure has spread, on the copy underneath.
  final double soft;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: _PenPainter(strokes, color, soft),
  );
}

class _PenPainter extends CustomPainter {
  _PenPainter(this.strokes, this.color, this.soft);
  final Strokes strokes;
  final Color color;
  final double soft;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w * .0095 * (1 + soft * .35);
    if (soft > 0) {
      pen.maskFilter = MaskFilter.blur(BlurStyle.normal, soft * .55);
    }
    for (final s in strokes) {
      if (s.length == 1) {
        canvas.drawCircle(s.first * w, w * .006, Paint()..color = color);
        continue;
      }
      final p = Path()..moveTo(s.first.dx * w, s.first.dy * w);
      for (var i = 1; i < s.length - 1; i++) {
        final m = (s[i] + s[i + 1]) / 2 * w;
        p.quadraticBezierTo(s[i].dx * w, s[i].dy * w, m.dx, m.dy);
      }
      p.lineTo(s.last.dx * w, s.last.dy * w);
      canvas.drawPath(p, pen);
    }
  }

  @override
  bool shouldRepaint(_PenPainter o) =>
      o.strokes != strokes || o.color != color || o.soft != soft;
}
