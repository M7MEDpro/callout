import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/tones.dart';
import '../data/models.dart';
import '../state/book.dart';
import 'job_page.dart';
import 'photos.dart';
import 'receipt.dart';

/// A closed job, to look at and not to change.
class CopyPage extends ConsumerWidget {
  const CopyPage(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(bookProvider.select((b) => b.day))!;
    final j = day.job(id);
    final a = j.shot(When.before), b = j.shot(When.after);
    return Scaffold(
      backgroundColor: Tones.bench,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(10, 4, 10, 0),
              child: BackWord(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
                children: [
                  if (j.stage == Stage.finished)
                    yellowCopy(j, day)
                  else ...[
                    Text(j.customer.name, style: type(37, weight: 780)),
                    const SizedBox(height: 8),
                    Text(
                      '${j.reason?.label ?? 'Not done'}. Closed at ${clock(j.endedAt!)}.',
                      style: type(20, height: 1.35),
                    ),
                  ],
                  if (a != null && b != null) ...[
                    const SizedBox(height: 20),
                    Wipe(before: a, after: b),
                  ],
                  if (j.note.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text('Note', style: type(21, weight: 700)),
                    const SizedBox(height: 4),
                    Text(j.note, style: type(19, height: 1.4)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
