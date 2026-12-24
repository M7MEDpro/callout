import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/buttons.dart';
import '../core/motion.dart';
import '../core/pad.dart';
import '../core/tally.dart';
import '../core/tones.dart';
import '../data/models.dart';
import '../state/book.dart';

class VanPage extends ConsumerWidget {
  const VanPage(this.day, {super.key});
  final Day day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final short = day.van.where((p) => p.short > 0).toList();
    final top = MediaQuery.paddingOf(context).top;
    return ListView(
      padding: EdgeInsets.fromLTRB(16, top + 12, 16, 22),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text('The van', style: type(31, weight: 750)),
        ),
        const SizedBox(height: 14),
        AnimatedSize(
          duration: const Duration(milliseconds: 420),
          curve: easeOut,
          alignment: Alignment.topCenter,
          child: short.isEmpty
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 16),
                  child: Text(
                    'Everything is where it should be.',
                    style: type(20),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Pick up ${missing(day.van)}.',
                        style: type(22, weight: 520, height: 1.35),
                      ),
                      const SizedBox(height: 14),
                      BigButton(
                        'I’ve got them',
                        onTap: ref.read(bookProvider.notifier).restock,
                      ),
                    ],
                  ),
                ),
        ),
        Sheet(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
          child: Column(
            children: [
              for (final (i, p) in day.van.indexed)
                Container(
                  constraints: const BoxConstraints(minHeight: 70),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: i == 0
                      ? null
                      : const BoxDecoration(
                          border: Border(top: BorderSide(color: Tones.rule)),
                        ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name, style: type(20, weight: 600)),
                            Text(
                              p.short > 0
                                  ? '${p.short} short of ${p.keep}'
                                  : 'Keep ${p.keep}',
                              style: p.short > 0
                                  ? type(17, weight: 650, color: Tones.stop)
                                  : type(17, color: Tones.soft),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Tally(p.inVan, of: p.keep),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
