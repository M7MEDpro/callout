import 'package:flutter/widgets.dart';

import 'tones.dart';

/// A sheet off the pad, with the row of perforations it tears along.
class Sheet extends StatelessWidget {
  const Sheet({
    super.key,
    required this.child,
    this.color = Tones.sheet,
    this.lift = 1,
    this.padding = const EdgeInsets.fromLTRB(22, 30, 22, 22),
    this.torn = false,
  });

  final Widget child;
  final Color color;
  final double lift;
  final EdgeInsets padding;

  /// Off the pad: the top edge is little half circles instead of holes.
  final bool torn;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: SheetPainter(color, lift, torn),
    child: Padding(padding: padding, child: child),
  );
}

class SheetPainter extends CustomPainter {
  const SheetPainter(this.color, this.lift, this.torn);
  final Color color;
  final double lift;
  final bool torn;

  static const _r = 2.6, _pitch = 11.0, _at = 13.0;

  static Path outline(Size s, bool torn) {
    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, torn ? _at : 0, s.width, s.height - (torn ? _at : 0)),
      topLeft: Radius.circular(torn ? 0 : 7),
      topRight: Radius.circular(torn ? 0 : 7),
      bottomLeft: const Radius.circular(4),
      bottomRight: const Radius.circular(4),
    );
    final holes = Path();
    final n = (s.width / _pitch).floor();
    final x0 = (s.width - (n - 1) * _pitch) / 2;
    for (var i = 0; i < n; i++) {
      holes.addOval(
        Rect.fromCircle(center: Offset(x0 + i * _pitch, _at), radius: _r),
      );
    }
    return Path.combine(
      PathOperation.difference,
      Path()..addRRect(body),
      holes,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = outline(size, torn);
    if (lift > 0) {
      canvas
        ..drawPath(
          path.shift(Offset(0, 9 * lift)),
          Paint()
            ..color = const Color(0x2E1B2860)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 13 * lift),
        )
        ..drawPath(
          path.shift(const Offset(0, 1)),
          Paint()
            ..color = const Color(0x2E1B2860)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
        );
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(SheetPainter o) =>
      o.color != color || o.lift != lift || o.torn != torn;
}

/// The edges of the sheets still under this one.
class Pad extends StatelessWidget {
  const Pad({super.key, required this.left, required this.child});

  final int left;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final n = left.clamp(0, 4);
    return Stack(
      children: [
        for (var i = n; i > 0; i--)
          Positioned(
            left: 3.0 * i,
            right: 3.0 * i,
            top: 20,
            bottom: (n - i) * 6.0,
            child: CustomPaint(
              painter: SheetPainter(
                i.isOdd ? Tones.copy : Tones.sheetBack,
                i == n ? 1 : .15,
                false,
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: n * 6.0),
          child: child,
        ),
      ],
    );
  }
}
