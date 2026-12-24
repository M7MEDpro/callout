import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'motion.dart';

/// A tappable surface that gives under the finger.
class Press extends StatefulWidget {
  const Press({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.965,
    this.label,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final String? label;

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> with SingleTickerProviderStateMixin {
  late final _c = AnimationController.unbounded(vsync: this, value: 0);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _down(_) {
    _c.animateTo(1, duration: const Duration(milliseconds: 90), curve: easeOut);
  }

  void _up() => _c.springTo(0);

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? _down : null,
        onTapCancel: enabled ? _up : null,
        onTapUp: enabled ? (_) => _up() : null,
        onTap: enabled
            ? () {
                HapticFeedback.lightImpact();
                widget.onTap!();
              }
            : null,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, child) => Transform.scale(
            scale: 1 - (1 - widget.scale) * _c.value,
            child: child,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
