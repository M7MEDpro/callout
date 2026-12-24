import 'package:flutter/widgets.dart';

import 'press.dart';
import 'tones.dart';

/// Tall enough for a gloved thumb.
class BigButton extends StatelessWidget {
  const BigButton(this.label, {super.key, required this.onTap, this.sub});

  final String label;
  final String? sub;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    label: sub == null ? label : '$label. $sub',
    scale: .975,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
      decoration: BoxDecoration(
        color: onTap == null ? Tones.benchDeep : Tones.canary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ExcludeSemantics(
        child: Row(
          mainAxisAlignment: sub == null
              ? MainAxisAlignment.center
              : MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(label, style: type(23, weight: 700))),
            if (sub != null) Text(sub!, style: type(23, weight: 450)),
          ],
        ),
      ),
    ),
  );
}

class PlainButton extends StatelessWidget {
  const PlainButton(
    this.label, {
    super.key,
    required this.onTap,
    this.color = Tones.carbon,
    this.fill = Tones.bench,
  });

  final String label;
  final VoidCallback? onTap;
  final Color color, fill;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    label: label,
    child: Container(
      constraints: const BoxConstraints(minHeight: 56),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(13),
      ),
      child: ExcludeSemantics(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: type(18.5, weight: 600, color: color),
        ),
      ),
    ),
  );
}

/// A tick drawn the way a pen draws one: down, then up and away.
class Tick extends StatelessWidget {
  const Tick(this.t, {super.key, this.size = 34, this.color = Tones.carbon});

  final double t, size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _TickPainter(t, color));
}

class _TickPainter extends CustomPainter {
  _TickPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final s = size.width;
    final path = Path()
      ..moveTo(s * .16, s * .54)
      ..quadraticBezierTo(s * .30, s * .66, s * .37, s * .82)
      ..quadraticBezierTo(s * .56, s * .40, s * .94, s * .10);
    final m = path.computeMetrics().first;
    canvas.drawPath(
      m.extractPath(0, m.length * t.clamp(0, 1)),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .115
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter o) => o.t != t || o.color != color;
}
