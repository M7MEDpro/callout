import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/buttons.dart';
import '../core/motion.dart';
import '../core/press.dart';
import '../core/slide.dart';
import '../core/tones.dart';
import '../state/book.dart';

String signalText(Book b) => switch ((b.online, b.waiting)) {
  (true, 0) => 'Everything is sent',
  (true, final n) => 'Sending ${count(n, 'change')}',
  (false, 0) => 'No signal, carry on',
  (false, final n) => 'No signal, ${count(n, 'change')} kept here',
};

/// Says where your work is. There is always an answer, so there's never a
/// reason to wonder.
class SignalLine extends ConsumerWidget {
  const SignalLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(bookProvider);
    final text = signalText(b);
    return Press(
      label: text,
      onTap: () => lift<void>(context, (_) => const _SignalSheet()),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Mast(b.online, b.waiting > 0),
              const SizedBox(width: 9),
              Flexible(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  layoutBuilder: (now, before) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...before, ?now],
                  ),
                  child: Text(
                    text,
                    key: ValueKey(text),
                    style: type(17, weight: 520),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Three bars. They fill while sending and stand empty without signal.
class _Mast extends StatefulWidget {
  const _Mast(this.online, this.busy);
  final bool online, busy;

  @override
  State<_Mast> createState() => _MastState();
}

class _MastState extends State<_Mast> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  void _set() {
    if (widget.online && widget.busy && !reduceMotion(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _set();
  }

  @override
  void didUpdateWidget(_Mast old) {
    super.didUpdateWidget(old);
    _set();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: widget.online ? 1 : 0),
    duration: const Duration(milliseconds: 420),
    curve: easeOut,
    builder: (_, on, _) => AnimatedBuilder(
      animation: _c,
      builder: (_, _) =>
          CustomPaint(size: const Size(22, 19), painter: _Bars(on, _c.value)),
    ),
  );
}

class _Bars extends CustomPainter {
  _Bars(this.on, this.t);
  final double on, t;

  @override
  void paint(Canvas canvas, Size s) {
    for (var i = 0; i < 3; i++) {
      final h = s.height * (.42 + .29 * i);
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * 8.0, s.height - h, 5.4, h),
        const Radius.circular(1.6),
      );
      canvas.drawRRect(r, Paint()..color = Tones.carbon.withValues(alpha: .22));
      final wave = t == 0 ? 1.0 : span(t, i * .22, i * .22 + .3);
      final fill = h * on * wave;
      canvas
        ..save()
        ..clipRRect(r)
        ..drawRect(
          Rect.fromLTWH(i * 8.0, s.height - fill, 5.4, fill),
          Paint()..color = Tones.carbon,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Bars o) => o.on != on || o.t != t;
}

class _SignalSheet extends ConsumerWidget {
  const _SignalSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(bookProvider);
    final demo = ref.watch(demoProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(signalText(b), style: type(27, weight: 700)),
        const SizedBox(height: 10),
        Text(
          'Everything you do is saved on this phone first and goes to the '
          'office when there’s signal. You can close the app in between.',
          style: type(18, height: 1.4),
        ),
        const SizedBox(height: 22),
        if (b.waiting > 0 && !b.online) ...[
          PlainButton(
            'Try again now',
            onTap: ref.read(bookProvider.notifier).sync,
          ),
          const SizedBox(height: 10),
        ],
        if (demo != null)
          StatefulBuilder(
            builder: (_, set) => PlainButton(
              demo.signal ? 'Demo: lose the signal' : 'Demo: get it back',
              onTap: () {
                set(() => demo.signal = !demo.signal);
                ref.read(bookProvider.notifier).sync();
              },
            ),
          ),
      ],
    );
  }
}

/// What the office turned down, said once.
class RefusalNote extends ConsumerWidget {
  const RefusalNote({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final why = ref.watch(bookProvider.select((b) => b.refusal));
    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: easeOut,
      alignment: Alignment.topCenter,
      child: why == null
          ? const SizedBox(width: double.infinity)
          : Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.fromLTRB(18, 12, 8, 12),
              decoration: BoxDecoration(
                color: Tones.stop,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$why Your change was undone.',
                      style: type(17.5, weight: 520, color: Tones.sheet),
                    ),
                  ),
                  Press(
                    label: 'OK',
                    onTap: ref.read(bookProvider.notifier).heard,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'OK',
                        style: type(18, weight: 700, color: Tones.sheet),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
