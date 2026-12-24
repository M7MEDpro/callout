import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/buttons.dart';
import '../core/motion.dart';
import '../core/press.dart';
import '../core/rolling_number.dart';
import '../core/slide.dart';
import '../core/tally.dart';
import '../core/tones.dart';
import '../data/changes.dart';
import '../data/models.dart';
import '../state/book.dart';
import '../today/signal.dart';
import 'photos.dart';
import 'reach.dart';
import 'sign_page.dart';

/// One sheet, top to bottom, in the order the work happens.
class JobPage extends ConsumerStatefulWidget {
  const JobPage(this.id, {super.key});
  final String id;

  @override
  ConsumerState<JobPage> createState() => _JobPageState();
}

class _JobPageState extends ConsumerState<JobPage> {
  final _checks = GlobalKey();

  Future<void> _sign(Job j, int left) async {
    if (left > 0) {
      HapticFeedback.mediumImpact();
      return Scrollable.ensureVisible(
        _checks.currentContext!,
        duration: const Duration(milliseconds: 480),
        curve: easeInOut,
        alignment: .1,
      );
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push(_Up(SignPage(j.id)));
  }

  Future<void> _cannot(Job j) => lift<void>(
    context,
    (c) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('What stopped it?', style: type(27, weight: 700)),
        const SizedBox(height: 6),
        Text(
          'This closes the job. The office will book it again.',
          style: type(18, color: Tones.soft),
        ),
        const SizedBox(height: 18),
        for (final r in Reason.values) ...[
          PlainButton(
            r.label,
            onTap: () {
              ref.read(bookProvider.notifier).fail(j, r);
              Navigator.of(context).popUntil((r) => r.isFirst);
            },
          ),
          const SizedBox(height: 10),
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final day = ref.watch(bookProvider.select((b) => b.day))!;
    final j = day.jobs.where((x) => x.id == widget.id).firstOrNull;
    if (j == null) return const _Gone();
    final notes = ref.read(bookProvider.notifier);
    final c = j.customer;
    final started = j.stage != Stage.waiting;
    final left = j.checks.where((x) => !x.done).length;
    final pad = MediaQuery.paddingOf(context);

    return Scaffold(
      backgroundColor: Tones.sheet,
      body: Column(
        children: [
          SizedBox(height: pad.top),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 22, 0),
            child: Row(
              children: [
                const BackWord(),
                const Spacer(),
                Text('Job ${j.number}', style: type(18, weight: 560)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
              // Everything stays built, so typing and scrolling can't lose it.
              scrollCacheExtent: const ScrollCacheExtent.pixels(4000),
              children: [
                const RefusalNote(),
                Text(c.name, style: type(39, weight: 780, height: 1.06)),
                const SizedBox(height: 8),
                Text('${c.street}, ${c.area}', style: type(19)),
                _Reveal(
                  open: started,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: Clock(j),
                  ),
                ),
                const SizedBox(height: 18),
                Reach(c),
                const SizedBox(height: 24),
                _Fact('The problem', j.problem),
                _Fact('The unit', j.unit),
                if (j.access.isNotEmpty) _Fact('Getting in', j.access),
                if (j.lastTime.isNotEmpty) _Fact('Last time', j.lastTime),
                _Reveal(
                  open: started,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Title('Checks', key: _checks),
                      for (final x in j.checks)
                        CheckRow(
                          x,
                          onTap: () => notes.check(j, x, done: !x.done),
                        ),
                      const _Title('Photos'),
                      Photos(j),
                      const _Title('Parts'),
                      PartsUsed(j, day),
                      const _Title('Note for the office'),
                      _Note(j),
                      const SizedBox(height: 26),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                PlainButton('I can’t do this job', onTap: () => _cannot(j)),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + pad.bottom),
            decoration: const BoxDecoration(
              color: Tones.sheet,
              boxShadow: [
                BoxShadow(
                  color: Color(0x1F1B2860),
                  blurRadius: 14,
                  offset: Offset(0, -3),
                ),
              ],
            ),
            child: !started
                ? BigButton('Start the job', onTap: () => notes.start(j))
                : _Ticking(
                    builder: (now) => BigButton(
                      left > 0
                          ? '${count(left, 'check')} left'
                          : 'Get it signed',
                      sub: money(Bill(j, day, now).total),
                      onTap: () => _sign(j, left),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Gone extends StatelessWidget {
  const _Gone();
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Tones.sheet,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('The office moved this job.', style: type(31, weight: 750)),
            const SizedBox(height: 18),
            PlainButton('Back to the day', onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    ),
  );
}

class BackWord extends StatelessWidget {
  const BackWord({super.key});
  @override
  Widget build(BuildContext context) => Press(
    label: 'Back',
    onTap: () => Navigator.maybePop(context),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(size: const Size(10, 17), painter: _Chevron()),
            const SizedBox(width: 10),
            Text('Back', style: type(19, weight: 600)),
          ],
        ),
      ),
    ),
  );
}

class _Chevron extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) => canvas.drawPath(
    Path()
      ..moveTo(s.width - 1, 1)
      ..lineTo(1, s.height / 2)
      ..lineTo(s.width - 1, s.height - 1),
    Paint()
      ..color = Tones.carbon
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
  @override
  bool shouldRepaint(_Chevron o) => false;
}

/// Comes up over the job, like turning the pad to face someone.
class _Up extends PageRouteBuilder<void> {
  _Up(Widget page)
    : super(
        transitionDuration: const Duration(milliseconds: 460),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (context, a, _, child) => reduceMotion(context)
            ? FadeTransition(opacity: a, child: child)
            : SlideTransition(
                position: a.drive(
                  Tween(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).chain(CurveTween(curve: const Cubic(.32, .72, 0, 1))),
                ),
                child: child,
              ),
      );
}

/// Grows into place the first time [open] turns true.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.open, required this.child});
  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: open ? 1 : 0),
    duration: Duration(milliseconds: reduceMotion(context) ? 1 : 620),
    curve: easeOut,
    builder: (_, t, child) => t == 0
        ? const SizedBox(width: double.infinity)
        : ClipRect(
            clipBehavior: t == 1 ? Clip.none : Clip.hardEdge,
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: t,
              child: Opacity(opacity: span(t, .1, .8), child: child),
            ),
          ),
    child: child,
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 30, bottom: 12),
    child: Semantics(
      header: true,
      child: Text(text, style: type(24, weight: 700)),
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.name, this.text);
  final String name, text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: type(16.5, color: Tones.soft)),
        const SizedBox(height: 1),
        Text(text, style: type(20.5, weight: 520, height: 1.3)),
      ],
    ),
  );
}

/// Rebuilds every second with the time it is.
class _Ticking extends ConsumerStatefulWidget {
  const _Ticking({required this.builder});
  final Widget Function(DateTime now) builder;
  @override
  ConsumerState<_Ticking> createState() => _TickingState();
}

class _TickingState extends ConsumerState<_Ticking> {
  late final _t = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );
  @override
  void initState() {
    super.initState();
    _t.isActive;
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(ref.read(nowProvider)());
}

class Clock extends StatelessWidget {
  const Clock(this.job, {super.key});
  final Job job;

  @override
  Widget build(BuildContext context) => job.startedAt == null
      ? const SizedBox()
      : _Ticking(
          builder: (now) {
            final d = (job.endedAt ?? now).difference(job.startedAt!);
            final s = d.isNegative ? 0 : d.inSeconds;
            String two(int n) => '$n'.padLeft(2, '0');
            final extra = extraHalves(Duration(seconds: s));
            final next = job.startedAt!.add(Duration(minutes: 60 + 30 * extra));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: RollingNumber(
                    '${s ~/ 3600}:${two(s ~/ 60 % 60)}:${two(s % 60)}',
                    duration: const Duration(milliseconds: 260),
                    style: type(58, weight: 700, height: 1.05),
                  ),
                ),
                Text(
                  extra == 0
                      ? 'The visit covers you until ${clock(next)}'
                      : '${count(extra, 'extra half hour')}, next at ${clock(next)}',
                  style: type(17.5, color: Tones.soft),
                ),
              ],
            );
          },
        );
}

class CheckRow extends StatelessWidget {
  const CheckRow(this.check, {super.key, required this.onTap});
  final Check check;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: check.done,
    child: Press(
      scale: .985,
      onTap: onTap,
      label: check.label,
      child: Container(
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Tones.rule)),
        ),
        child: ExcludeSemantics(
          child: Row(
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 3,
                      top: 8,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          border: Border.all(color: Tones.soft, width: 2),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                    // Bigger than its box, like everyone's.
                    Positioned(
                      left: 5,
                      top: -3,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: check.done ? 1 : 0),
                        duration: Duration(
                          milliseconds: reduceMotion(context)
                              ? 1
                              : check.done
                              ? 320
                              : 140,
                        ),
                        curve: Curves.easeInOut,
                        builder: (_, t, _) => Tick(t, size: 40),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(check.label, style: type(20.5))),
            ],
          ),
        ),
      ),
    ),
  );
}

class PartsUsed extends ConsumerWidget {
  const PartsUsed(this.job, this.day, {super.key});
  final Job job;
  final Day day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.read(bookProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: easeOut,
          alignment: Alignment.topCenter,
          child: Column(
            children: [
              for (final MapEntry(key: id, value: n) in job.used.entries)
                if (day.part(id) case final p?)
                  Padding(
                    key: ValueKey(id),
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.name, style: type(20, weight: 600)),
                              Text(
                                '${money(p.price)} each',
                                style: type(17, color: Tones.soft),
                              ),
                            ],
                          ),
                        ),
                        _Step(
                          '−',
                          'One less ${p.name}',
                          () => notes.use(job, p, n - 1),
                        ),
                        SizedBox(
                          width: 46,
                          child: Center(
                            child: RollingNumber(
                              '$n',
                              duration: const Duration(milliseconds: 260),
                              style: type(25, weight: 700),
                            ),
                          ),
                        ),
                        _Step(
                          '+',
                          'One more ${p.name}',
                          p.inVan > 0 ? () => notes.use(job, p, n + 1) : null,
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
        PlainButton(
          job.used.isEmpty ? 'Take a part from the van' : 'Take another part',
          onTap: () => lift<void>(
            context,
            (c) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('In the van', style: type(27, weight: 700)),
                const SizedBox(height: 10),
                for (final p in day.van)
                  Press(
                    scale: .985,
                    label:
                        '${p.name}, ${money(p.price)}, ${p.inVan} in the van',
                    onTap: p.inVan == 0
                        ? null
                        : () {
                            notes.use(job, p, (job.used[p.id] ?? 0) + 1);
                            Navigator.pop(c);
                          },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 64),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: Tones.rule)),
                      ),
                      child: ExcludeSemantics(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.name, style: type(20, weight: 600)),
                                  Text(
                                    money(p.price),
                                    style: type(17, color: Tones.soft),
                                  ),
                                ],
                              ),
                            ),
                            if (p.inVan == 0)
                              Text('None left', style: type(18))
                            else
                              Tally(p.inVan),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.sign, this.label, this.onTap);
  final String sign, label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    label: label,
    scale: .9,
    child: Container(
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Tones.bench,
        borderRadius: BorderRadius.circular(13),
      ),
      child: ExcludeSemantics(
        child: Text(
          sign,
          textScaler: TextScaler.noScaling,
          style: type(
            30,
            weight: 600,
            height: 1,
            color: onTap == null ? Tones.benchDeep : Tones.carbon,
          ),
        ),
      ),
    ),
  );
}

/// Saves itself a moment after you stop typing, and when you leave.
class _Note extends ConsumerStatefulWidget {
  const _Note(this.job);
  final Job job;
  @override
  ConsumerState<_Note> createState() => _NoteState();
}

class _NoteState extends ConsumerState<_Note> {
  late final _text = TextEditingController(text: widget.job.note);
  late final BookNotifier _notes;
  Timer? _soon;
  late String _saved = widget.job.note;

  @override
  void initState() {
    super.initState();
    _notes = ref.read(bookProvider.notifier);
  }

  void _save() {
    _soon?.cancel();
    if (_text.text == _saved) return;
    _saved = _text.text;
    _notes.note(widget.job, _saved);
  }

  @override
  void dispose() {
    // After this frame: the page is still being taken down.
    _soon?.cancel();
    if (_text.text != _saved) {
      final job = widget.job, text = _text.text, notes = _notes;
      Future.microtask(() => notes.note(job, text));
    }
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _text,
    onChanged: (_) {
      _soon?.cancel();
      _soon = Timer(const Duration(milliseconds: 800), _save);
    },
    onTapOutside: (_) {
      FocusManager.instance.primaryFocus?.unfocus();
      _save();
    },
    minLines: 3,
    maxLines: 8,
    maxLength: 2000,
    textCapitalization: TextCapitalization.sentences,
    cursorColor: Tones.carbon,
    style: type(20, height: 1.4),
    decoration: InputDecoration(
      counterText: '',
      hintText: 'What you found, what you did',
      hintStyle: type(20, height: 1.4, color: Tones.soft),
      filled: true,
      fillColor: Tones.bench.withValues(alpha: .5),
      contentPadding: const EdgeInsets.all(16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
