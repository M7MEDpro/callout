import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/buttons.dart';
import '../core/motion.dart';
import '../core/press.dart';
import '../core/slide.dart';
import '../core/tones.dart';
import '../data/models.dart';
import '../state/book.dart';

ImageProvider photoOf(String path) => path.startsWith('assets/')
    ? AssetImage(path)
    : path.startsWith('http')
    ? NetworkImage(path)
    : FileImage(File(path)) as ImageProvider;

String _name(When w) => w == When.before ? 'Before' : 'After';

/// Two frames to fill. Once both are, they become one picture you can wipe.
class Photos extends ConsumerWidget {
  const Photos(this.job, {super.key});
  final Job job;

  Future<void> _take(BuildContext context, WidgetRef ref, When w) async {
    final notes = ref.read(bookProvider.notifier);
    final demo = ref.read(demoProvider) != null;
    await lift<void>(
      context,
      (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${_name(w)} photo', style: type(27, weight: 700)),
          const SizedBox(height: 18),
          BigButton(
            'Open the camera',
            onTap: () {
              Navigator.pop(c);
              notes.photo(job, w);
            },
          ),
          const SizedBox(height: 10),
          PlainButton(
            'Choose one I already took',
            onTap: () {
              Navigator.pop(c);
              notes.photo(job, w, gallery: true);
            },
          ),
          if (demo) ...[
            const SizedBox(height: 10),
            PlainButton(
              'Demo: use a sample photo',
              onTap: () {
                Navigator.pop(c);
                notes.photo(job, w, path: 'assets/demo/${w.name}.jpg');
              },
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = job.shot(When.before), b = job.shot(When.after);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      child: a != null && b != null
          ? Column(
              key: const ValueKey('both'),
              children: [
                Wipe(before: a, after: b),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final w in When.values) ...[
                      if (w == When.after) const SizedBox(width: 10),
                      Expanded(
                        child: PlainButton(
                          'Retake ${w.name}',
                          onTap: () => _take(context, ref, w),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            )
          : Row(
              key: const ValueKey('one'),
              children: [
                for (final (w, s) in [(When.before, a), (When.after, b)]) ...[
                  if (w == When.after) const SizedBox(width: 10),
                  Expanded(
                    child: Press(
                      label: s == null
                          ? 'Take the ${w.name} photo'
                          : '${_name(w)} photo, taken',
                      onTap: () => _take(context, ref, w),
                      child: AspectRatio(
                        aspectRatio: 4 / 5,
                        child: ExcludeSemantics(
                          child: s == null
                              ? CustomPaint(
                                  painter: _Corners(),
                                  child: Center(
                                    child: Text(
                                      _name(w),
                                      style: type(21, weight: 600),
                                    ),
                                  ),
                                )
                              : _Developing(s),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

/// The marks in a camera's viewfinder.
class _Corners extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(8)),
      Paint()..color = Tones.bench,
    );
    final pen = Paint()
      ..color = Tones.carbon
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    const i = 16.0, l = 20.0;
    for (final (x, y) in [(0, 0), (1, 0), (0, 1), (1, 1)]) {
      final c = Offset(x == 0 ? i : s.width - i, y == 0 ? i : s.height - i);
      final dx = x == 0 ? l : -l, dy = y == 0 ? l : -l;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx + dx, c.dy)
          ..lineTo(c.dx, c.dy)
          ..lineTo(c.dx, c.dy + dy),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_Corners o) => false;
}

/// Arrives as a carbon copy and takes its colours from there.
class _Developing extends StatelessWidget {
  const _Developing(this.shot);
  final Shot shot;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(shot.id),
    tween: Tween(begin: reduceMotion(context) ? 1 : 0, end: 1),
    duration: const Duration(milliseconds: 1300),
    builder: (_, t, child) {
      final c = easeInOut.transform(span(t, .25, 1));
      double at(double a, double b) => mix(a, b, c);
      // Dark goes to carbon blue, light to paper.
      List<double> row(double lo, double hi, int me) => [
        for (final (i, l) in [.30, .59, .11].indexed)
          at(l * (hi - lo) / 255, i == me ? 1 : 0),
        0,
        at(lo, 0),
      ];
      return ColorFiltered(
        colorFilter: ColorFilter.matrix([
          ...row(34, 250, 0),
          ...row(47, 250, 1),
          ...row(120, 252, 2),
          0,
          0,
          0,
          1,
          0,
        ]),
        child: Opacity(opacity: span(t, 0, .2), child: child),
      );
    },
    child: ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: _Photo(shot),
    ),
  );
}

class _Photo extends StatelessWidget {
  const _Photo(this.shot);
  final Shot shot;

  @override
  Widget build(BuildContext context) => Image(
    image: photoOf(shot.path),
    fit: BoxFit.cover,
    width: double.infinity,
    height: double.infinity,
    gaplessPlayback: true,
    errorBuilder: (_, _, _) => ColoredBox(
      color: Tones.bench,
      child: Center(
        child: Text(
          'Shows when there’s signal',
          textAlign: TextAlign.center,
          style: type(17),
        ),
      ),
    ),
  );
}

class Wipe extends StatefulWidget {
  const Wipe({super.key, required this.before, required this.after});
  final Shot before, after;

  @override
  State<Wipe> createState() => _WipeState();
}

class _WipeState extends State<Wipe> with SingleTickerProviderStateMixin {
  // Opens on "before" and wipes itself half way, to show that it can.
  late final _c = AnimationController(vsync: this, value: 1);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _c.animateTo(
        .5,
        duration: Duration(milliseconds: reduceMotion(context) ? 1 : 1100),
        curve: easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: LayoutBuilder(
      builder: (_, box) => Semantics(
        label: 'Before and after. Drag sideways to compare.',
        slider: true,
        value: '${((1 - _c.value) * 100).round()}%',
        child: GestureDetector(
          onHorizontalDragStart: (_) {
            _c.stop();
            HapticFeedback.selectionClick();
          },
          onHorizontalDragUpdate: (d) =>
              _c.value += d.primaryDelta! / box.maxWidth,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, _) {
                final x = _c.value * box.maxWidth;
                Widget word(String s, Alignment a, double show) => Align(
                  alignment: a,
                  child: Opacity(
                    opacity: show.clamp(0, 1),
                    child: Container(
                      margin: const EdgeInsets.all(12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Tones.sheet,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(s, style: type(17, weight: 600)),
                    ),
                  ),
                );
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    _Photo(widget.after),
                    ClipRect(clipper: _LeftOf(x), child: _Photo(widget.before)),
                    word('Before', Alignment.bottomLeft, (x - 60) / 40),
                    word(
                      'After',
                      Alignment.bottomRight,
                      (box.maxWidth - x - 50) / 40,
                    ),
                    Positioned(
                      left: x - 26,
                      top: 0,
                      bottom: 0,
                      width: 52,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(width: 4, color: Tones.canary),
                          Container(
                            width: 46,
                            height: 46,
                            decoration: const BoxDecoration(
                              color: Tones.canary,
                              shape: BoxShape.circle,
                            ),
                            child: CustomPaint(painter: _Arrows()),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

class _LeftOf extends CustomClipper<Rect> {
  _LeftOf(this.x);
  final double x;
  @override
  Rect getClip(Size s) => Rect.fromLTWH(0, 0, x, s.height);
  @override
  bool shouldReclip(_LeftOf o) => o.x != x;
}

class _Arrows extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final pen = Paint()
      ..color = Tones.carbon
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final c = s.center(Offset.zero);
    for (final d in [-1.0, 1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(c.dx + d * 6, c.dy - 6)
          ..lineTo(c.dx + d * 12, c.dy)
          ..lineTo(c.dx + d * 6, c.dy + 6),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_Arrows o) => false;
}
