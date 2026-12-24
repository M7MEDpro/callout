import 'package:flutter/widgets.dart';

import 'motion.dart';

/// Digits that roll like a counter. Columns are keyed from the right, so
/// 9,500 to 10,000 keeps its thousands separator in place.
class RollingNumber extends StatelessWidget {
  const RollingNumber(
    this.text, {
    super.key,
    required this.style,
    this.duration = const Duration(milliseconds: 620),
  });

  final String text;
  final TextStyle style;
  final Duration duration;

  static const _west = '0123456789';
  static const _east = '٠١٢٣٤٥٦٧٨٩';

  @override
  Widget build(BuildContext context) {
    final chars = text.characters.toList();
    final arabic = chars.any(_east.contains);
    final digits = (arabic ? _east : _west).characters.toList();
    final probe = TextPainter(
      text: TextSpan(text: digits[0], style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    // Eastern digits vary a lot in width (the zero is a dot), so a column
    // eases between widths as it rolls instead of reserving the widest.
    final widths = [
      for (final d in digits)
        (probe
              ..text = TextSpan(text: d, style: style)
              ..layout())
            .width,
    ];
    final h = probe.height;
    probe.dispose();

    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < chars.length; i++)
              if (digits.contains(chars[i]))
                TweenAnimationBuilder<double>(
                  key: ValueKey('d${chars.length - i}'),
                  tween: Tween(end: digits.indexOf(chars[i]).toDouble()),
                  duration: duration + Duration(milliseconds: 40 * i),
                  curve: easeOut,
                  builder: (_, v, _) => ClipRect(
                    child: SizedBox(
                      width: mix(
                        widths[v.floor().clamp(0, 9)],
                        widths[v.ceil().clamp(0, 9)],
                        v - v.floor(),
                      ),
                      height: h,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (var d = v.floor(); d <= v.floor() + 1; d++)
                            if (d >= 0 && d <= 9)
                              Positioned(
                                top: (d - v) * h,
                                left: 0,
                                child: Text(digits[d], style: style),
                              ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Text(
                  chars[i],
                  key: ValueKey('s${chars.length - i}'),
                  style: style,
                ),
          ],
        ),
      ),
    );
  }
}
