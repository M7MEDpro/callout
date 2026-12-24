import 'package:flutter/widgets.dart';

import '../core/pad.dart';
import '../core/tones.dart';
import '../data/changes.dart';
import '../data/models.dart';
import 'signature.dart';

/// What was done and what it costs. The same sheet twice: white to sign, and
/// yellow with everything pressed through a little softer.
class Receipt extends StatelessWidget {
  const Receipt({
    super.key,
    required this.job,
    required this.day,
    required this.now,
    this.copy = false,
    this.lift = 1,
    required this.name,
    required this.sign,
  });

  final Job job;
  final Day day;
  final DateTime now;
  final bool copy;
  final double lift;
  final Widget name, sign;

  @override
  Widget build(BuildContext context) {
    final bill = Bill(job, day, now);
    final from = job.startedAt!, to = job.endedAt ?? now;
    Widget line(String a, String b, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              a,
              style: strong ? type(23, weight: 750) : type(18.5, height: 1.3),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            b,
            style: strong ? type(23, weight: 750) : type(18.5, weight: 600),
          ),
        ],
      ),
    );
    final done = job.checks.where((c) => c.done).map((c) => c.label);
    return Sheet(
      color: copy ? Tones.copy : Tones.sheet,
      lift: lift,
      torn: true,
      padding: const EdgeInsets.fromLTRB(22, 32, 22, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(job.customer.name, style: type(29, weight: 780, height: 1.1)),
          const SizedBox(height: 5),
          Text(
            '${longDay(from)}, ${clock(from)} to ${clock(to)}',
            style: type(17, color: copy ? Tones.carbon : Tones.soft),
          ),
          const SizedBox(height: 14),
          Text(job.problem, style: type(18.5, weight: 650)),
          if (done.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text('${done.join('. ')}.', style: type(17, height: 1.38)),
            ),
          const SizedBox(height: 13),
          _rule,
          const SizedBox(height: 7),
          line('Visit, first hour', money(visit)),
          if (bill.extra > 0)
            line(count(bill.extra, 'extra half hour'), money(bill.time)),
          for (final (p, n) in bill.parts)
            line(n == 1 ? p.name : '${p.name}, $n', money(p.price * n)),
          const SizedBox(height: 5),
          line('Total', money(bill.total), strong: true),
          const SizedBox(height: 8),
          _rule,
          const SizedBox(height: 6),
          name,
          const SizedBox(height: 6),
          sign,
        ],
      ),
    );
  }

  Widget get _rule =>
      Container(height: 1.4, color: Tones.carbon.withValues(alpha: .22));
}

/// The bottom of the yellow copy: nothing left to fill in.
Receipt yellowCopy(Job j, Day day, {double lift = 1}) => Receipt(
  job: j,
  day: day,
  now: j.endedAt!,
  copy: true,
  lift: lift,
  name: SizedBox(
    height: 50,
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text('Signed by ${j.signedBy}', style: type(19.5)),
    ),
  ),
  sign: AspectRatio(
    aspectRatio: 1 / Penned.ratio,
    child: Penned(j.signature, soft: 1),
  ),
);
