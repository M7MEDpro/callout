import 'package:flutter/material.dart';

import 'motion.dart';
import 'tones.dart';

/// A sheet that comes up from the bottom edge.
Future<T?> lift<T>(BuildContext context, WidgetBuilder child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Tones.sheet,
      barrierColor: const Color(0x471B2860),
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 380),
        reverseDuration: Duration(milliseconds: 240),
        curve: Cubic(.32, .72, 0, 1),
      ),
      builder: (c) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(c).height * .82,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
            child: child(c),
          ),
        ),
      ),
    );

/// The sheet you pressed grows into the page. The page itself is laid out once
/// at full size and shown through a window that opens from [from].
class OpenFrom<T> extends PageRouteBuilder<T> {
  OpenFrom(Rect from, Widget page)
    : super(
        transitionDuration: const Duration(milliseconds: 480),
        reverseTransitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (context, a, _, child) {
          if (reduceMotion(context)) {
            return FadeTransition(opacity: a, child: child);
          }
          final t = CurvedAnimation(
            parent: a,
            curve: const Cubic(.32, .72, 0, 1),
            reverseCurve: const Cubic(.4, 0, .7, .2),
          );
          final size = MediaQuery.sizeOf(context);
          return AnimatedBuilder(
            animation: t,
            child: child,
            builder: (_, child) {
              final r = Rect.lerp(from, Offset.zero & size, t.value)!;
              return Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ColoredBox(
                        color: Color.fromRGBO(27, 40, 96, .28 * t.value),
                      ),
                    ),
                  ),
                  Positioned.fromRect(
                    rect: r,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8 * (1 - t.value)),
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        minWidth: size.width,
                        maxWidth: size.width,
                        minHeight: size.height,
                        maxHeight: size.height,
                        child: Opacity(
                          opacity: span(a.value, 0, .3).clamp(0, 1),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
}

Rect rectOf(BuildContext c) {
  final b = c.findRenderObject()! as RenderBox;
  return b.localToGlobal(Offset.zero) & b.size;
}
