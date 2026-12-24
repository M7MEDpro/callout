import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../core/tones.dart';

/// A picture of a sheet being peeled up from one corner. The paper is wrapped
/// round a roller that travels across it: flat ahead of the roller, bent on it,
/// and lying upside down on top behind it.
class CurlPainter extends CustomPainter {
  CurlPainter(this.sheet, this.t) : super(repaint: t);

  final ui.Image sheet;
  final Animation<double> t;

  // From the bottom right corner, up and to the left.
  static final _n = Offset.fromDirection(math.pi * .5 - .38);
  static const _cols = 32, _rows = 64;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    // How far a point is towards the corner that lifts first.
    double along(Offset p) => p.dx * _n.dx + p.dy * _n.dy;
    final far = along(Offset(size.width, size.height));
    final near = math.min(0.0, along(Offset.zero));
    final r = ui.lerpDouble(20, 62, v)!;
    final roll = ui.lerpDouble(far, near - far * .62, v)!;

    // Where a point of the paper ends up, how high, and how far round.
    (Offset, double, double) bend(Offset p) {
      final s = along(p) - roll;
      if (s <= 0) return (p, 0, 0);
      final a = math.min(s / r, math.pi);
      final over = math.max(0.0, s - math.pi * r);
      final z = r * (1 - math.cos(a));
      return (p + _n * (r * math.sin(a) - over - s), z, a);
    }

    final pos = <Offset>[], tex = <Offset>[], round = <double>[];
    final sx = sheet.width / size.width, sy = sheet.height / size.height;
    final eye = Offset(size.width / 2, size.height * .45);
    for (var y = 0; y <= _rows; y++) {
      for (var x = 0; x <= _cols; x++) {
        final p = Offset(size.width * x / _cols, size.height * y / _rows);
        final (q, z, a) = bend(p);
        // Closer to the eye looks a little bigger.
        pos.add(eye + (q - eye) * (1 + z / 900) - Offset(0, z * .16));
        tex.add(Offset(p.dx * sx, p.dy * sy));
        round.add(a);
      }
    }

    final front = <int>[], back = <(double, List<int>)>[];
    for (var y = 0; y < _rows; y++) {
      for (var x = 0; x < _cols; x++) {
        final a = y * (_cols + 1) + x, b = a + 1, c = a + _cols + 1, d = c + 1;
        final mid = (round[a] + round[b] + round[c] + round[d]) / 4;
        final tri = [a, b, c, b, d, c];
        if (mid < math.pi / 2) {
          front.addAll(tri);
        } else {
          back.add((mid, tri));
        }
      }
    }
    back.sort((a, b) => a.$1.compareTo(b.$1));

    final xy = Float32List(pos.length * 2), uv = Float32List(pos.length * 2);
    for (var i = 0; i < pos.length; i++) {
      xy[i * 2] = pos[i].dx;
      xy[i * 2 + 1] = pos[i].dy;
      uv[i * 2] = tex[i].dx;
      uv[i * 2 + 1] = tex[i].dy;
    }
    Int32List shade(double Function(double) f, Color base) =>
        Int32List.fromList([
          for (final a in round)
            Color.from(
              alpha: 1,
              red: base.r * f(a),
              green: base.g * f(a),
              blue: base.b * f(a),
            ).toARGB32(),
        ]);
    void mesh(List<int> index, Int32List colors, Paint paint, BlendMode mode) {
      if (index.isEmpty) return;
      final v = ui.Vertices.raw(
        VertexMode.triangles,
        xy,
        textureCoordinates: uv,
        colors: colors,
        indices: Uint16List.fromList(index),
      );
      canvas.drawVertices(v, mode, paint);
      v.dispose();
    }

    mesh(
      front,
      shade(
        (a) => 1 - .30 * math.sin(math.min(a, math.pi / 2)),
        const Color(0xFFFFFFFF),
      ),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..shader = ui.ImageShader(
          sheet,
          TileMode.clamp,
          TileMode.clamp,
          Matrix4.identity().storage,
          filterQuality: FilterQuality.medium,
        ),
      BlendMode.modulate,
    );

    if (back.isNotEmpty) {
      // The shadow of the part that has come over, on whatever is under it.
      Offset corner(double x, double y) =>
          bend(Offset(x * size.width, y * size.height)).$1;
      final edge = Path();
      var first = true;
      for (var i = 0; i <= 60; i++) {
        // Once round the edge of the sheet, keeping what has lifted.
        final u = i / 15;
        final p = switch (i ~/ 15) {
          0 => (u, 0.0),
          1 => (1.0, u - 1),
          2 => (3 - u, 1.0),
          _ => (0.0, math.max(0.0, 4 - u)),
        };
        if (along(Offset(p.$1 * size.width, p.$2 * size.height)) < roll) {
          continue;
        }
        final q = corner(p.$1, p.$2);
        first ? edge.moveTo(q.dx, q.dy) : edge.lineTo(q.dx, q.dy);
        first = false;
      }
      canvas.save();
      canvas.clipRect((Offset.zero & size).inflate(30));
      canvas.drawPath(
        edge.shift(Offset(-4, r * .35)),
        Paint()
          ..color = const Color(0x4A1B2860)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .42),
      );
      canvas.restore();
      mesh(
        [for (final b in back) ...b.$2],
        shade(
          (a) => .80 + .20 * math.pow(1 - math.sin(a), 1.4).toDouble(),
          Tones.sheetBack,
        ),
        Paint(),
        BlendMode.dst,
      );
    }
  }

  @override
  bool shouldRepaint(CurlPainter o) => o.sheet != sheet;
}
