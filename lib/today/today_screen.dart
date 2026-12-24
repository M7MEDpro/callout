import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/bars.dart';
import '../core/buttons.dart';
import '../core/motion.dart';
import '../core/pad.dart';
import '../core/press.dart';
import '../core/slide.dart';
import '../core/tones.dart';
import '../data/changes.dart';
import '../data/models.dart';
import '../job/copy_page.dart';
import '../job/job_page.dart';
import '../job/reach.dart';
import '../job/signature.dart';
import '../state/book.dart';
import '../van/van_page.dart';
import 'signal.dart';

/// The two halves of the app, side by side: the work and the van.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  final _pages = PageController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pages.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) ref.read(bookProvider.notifier).sync();
  }

  double get _at => _pages.hasClients ? (_pages.page ?? 0) : 0;

  void _go(int i) => _pages.animateToPage(
    i,
    duration: Duration(milliseconds: reduceMotion(context) ? 1 : 420),
    curve: const Cubic(.32, .72, 0, 1),
  );

  @override
  Widget build(BuildContext context) {
    final day = ref.watch(bookProvider.select((b) => b.day));
    return BackCloses(
      watch: _pages,
      isOpen: () => _at > .5,
      close: () => _go(0),
      child: Scaffold(
        backgroundColor: Tones.bench,
        body: day == null
            ? Center(child: Text('Getting your day', style: type(22)))
            : Column(
                children: [
                  Expanded(
                    child: PageView(
                      controller: _pages,
                      children: [TodayPage(day), VanPage(day)],
                    ),
                  ),
                  _Tabs(_pages, () => _at, _go),
                ],
              ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs(this.watch, this.at, this.go);
  final Listenable watch;
  final double Function() at;
  final ValueChanged<int> go;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.only(bottom: 10),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: AnimatedBuilder(
        animation: watch,
        builder: (_, _) {
          final t = at();
          return Container(
            height: 62,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Tones.benchDeep,
              borderRadius: BorderRadius.circular(17),
            ),
            child: Stack(
              children: [
                Align(
                  alignment: Alignment(t * 2 - 1, 0),
                  child: FractionallySizedBox(
                    widthFactor: .5,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Tones.sheet,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final (i, s) in ['Today', 'The van'].indexed)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: t.round() == i,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => go(i),
                            child: Center(
                              child: Text(
                                s,
                                style: type(
                                  19,
                                  weight: mix(500, 700, 1 - (t - i).abs()),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class TodayPage extends ConsumerWidget {
  const TodayPage(this.day, {super.key});
  final Day day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = [
      ...day.jobs.where((j) => j.stage == Stage.started),
      ...day.jobs.where((j) => j.stage == Stage.waiting),
    ];
    final over = day.jobs.where((j) => j.over).toList()
      ..sort((a, b) => b.endedAt!.compareTo(a.endedAt!));
    final top = MediaQuery.paddingOf(context).top;
    return ListView(
      padding: EdgeInsets.fromLTRB(16, top + 12, 16, 22),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(longDay(day.date), style: type(31, weight: 750)),
              const SignalLine(),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const RefusalNote(),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: easeOut,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, .06),
                end: Offset.zero,
              ).animate(a),
              child: child,
            ),
          ),
          layoutBuilder: (now, before) => Stack(
            alignment: Alignment.topCenter,
            children: [...before, ?now],
          ),
          child: open.isEmpty
              ? DayDone(day, key: const ValueKey('done'))
              : _NextJob(
                  open.first,
                  open.length - 1,
                  key: ValueKey(open.first.id),
                ),
        ),
        if (open.length > 1) ...[
          const _Heading('After that'),
          for (final j in open.skip(1)) _Later(j, key: ValueKey(j.id)),
        ],
        if (over.isNotEmpty) ...[
          const _Heading('Closed'),
          for (final j in over) _Over(j, day, key: ValueKey(j.id)),
        ],
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 26, 6, 10),
    child: Text(text, style: type(21, weight: 700)),
  );
}

void _open(BuildContext c, Job j) => Navigator.of(
  c,
).push(OpenFrom<void>(rectOf(c), j.over ? CopyPage(j.id) : JobPage(j.id)));

class _NextJob extends ConsumerWidget {
  const _NextJob(this.job, this.left, {super.key});
  final Job job;
  final int left;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = job.customer;
    final going = job.stage == Stage.started;
    return Pad(
      left: left,
      child: Builder(
        builder: (sheet) => GestureDetector(
          onTap: () => _open(sheet, job),
          child: Sheet(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  going
                      ? 'On this since ${clock(job.startedAt!)}'
                      : 'Next, at ${clock(job.at)}',
                  style: type(18, weight: 560, color: Tones.soft),
                ),
                const SizedBox(height: 6),
                Text(c.name, style: type(37, weight: 780, height: 1.08)),
                const SizedBox(height: 10),
                Text(job.problem, style: type(21, height: 1.3)),
                const SizedBox(height: 4),
                Text(
                  '${c.street}, ${c.area}',
                  style: type(18, color: Tones.soft),
                ),
                const SizedBox(height: 22),
                Reach(c),
                const SizedBox(height: 10),
                BigButton(
                  going ? 'Back to the job' : 'Open the job',
                  onTap: () => _open(sheet, job),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Later extends StatelessWidget {
  const _Later(this.job, {super.key});
  final Job job;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Builder(
      builder: (row) => Press(
        scale: .985,
        label: '${clock(job.at)}, ${job.customer.name}, ${job.problem}',
        onTap: () => _open(row, job),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
          decoration: BoxDecoration(
            color: Tones.sheet,
            borderRadius: BorderRadius.circular(7),
          ),
          child: ExcludeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 74),
                  child: Text(clock(job.at), style: type(20, weight: 560)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(job.customer.name, style: type(20, weight: 700)),
                      const SizedBox(height: 2),
                      Text(job.problem, style: type(17.5, color: Tones.soft)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Yours to keep: the yellow copy, with their signature on it.
class _Over extends StatelessWidget {
  const _Over(this.job, this.day, {super.key});
  final Job job;
  final Day day;

  @override
  Widget build(BuildContext context) {
    final ok = job.stage == Stage.finished;
    final sub = ok
        ? '${clock(job.endedAt!)}, ${money(Bill(job, day, job.endedAt!).total)}'
        : job.reason?.label ?? 'Not done';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: reduceMotion(context) ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 620),
        curve: easeOut,
        builder: (_, t, child) => Transform.translate(
          offset: Offset(0, 26 * (1 - t)),
          child: Transform.rotate(
            angle: -.05 * (1 - t),
            child: Opacity(opacity: span(t, 0, .4), child: child),
          ),
        ),
        child: Builder(
          builder: (row) => Press(
            scale: .985,
            label: '${job.customer.name}, $sub',
            onTap: () => _open(row, job),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 14, 13),
              decoration: BoxDecoration(
                color: ok ? Tones.copy : Tones.sheetBack,
                borderRadius: BorderRadius.circular(4),
              ),
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(job.customer.name, style: type(20, weight: 700)),
                          const SizedBox(height: 2),
                          Text(sub, style: type(17.5)),
                        ],
                      ),
                    ),
                    if (ok)
                      SizedBox(
                        width: 104,
                        height: 104 * Penned.ratio,
                        child: Penned(job.signature, soft: .4),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DayDone extends StatelessWidget {
  const DayDone(this.day, {super.key});
  final Day day;

  @override
  Widget build(BuildContext context) {
    final done = day.jobs.where((j) => j.stage == Stage.finished).toList();
    final not = day.jobs.length - done.length;
    final time = done.fold(
      Duration.zero,
      (a, j) => a + j.endedAt!.difference(j.startedAt!),
    );
    final total = done.fold(0, (a, j) => a + Bill(j, day, j.endedAt!).total);
    final short = day.van.where((p) => p.short > 0).toList();
    Widget line(String a, String b) => Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(a, style: type(20))),
          const SizedBox(width: 12),
          Text(b, style: type(20, weight: 700)),
        ],
      ),
    );
    return Sheet(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            day.jobs.isEmpty ? 'Nothing booked today.' : 'That’s the day.',
            style: type(37, weight: 780, height: 1.08),
          ),
          if (day.jobs.isNotEmpty) ...[
            const SizedBox(height: 12),
            line('Jobs finished', '${done.length}'),
            if (not > 0) line('Couldn’t be done', '$not'),
            line('Time on jobs', span_(time)),
            line('Billed', money(total)),
          ],
          if (short.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Before tomorrow, pick up ${missing(day.van)}.',
              style: type(18, height: 1.4, color: Tones.soft),
            ),
          ],
        ],
      ),
    );
  }
}
