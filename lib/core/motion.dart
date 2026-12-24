import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// Every spring in the app. Nothing else defines its own.
abstract final class Springs {
  /// Direct responses to a finger: presses, snapping, toggles.
  static final snap = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 380),
    bounce: 0.18,
  );

  /// Large surfaces that travel.
  static final glide = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 620),
    bounce: 0.08,
  );

  /// Things with weight.
  static final weight = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 700),
    bounce: 0.32,
  );
}

const easeOut = Cubic(0.23, 1, 0.32, 1);
const easeInOut = Cubic(0.77, 0, 0.175, 1);

extension SpringTo on AnimationController {
  /// Springs to [target], keeping whatever velocity the value already has, so
  /// a gesture can take over mid-flight and hand back without a jump.
  TickerFuture springTo(
    double target, {
    SpringDescription? spring,
    double? velocity,
  }) {
    return animateWith(
      SpringSimulation(
        spring ?? Springs.snap,
        value,
        target,
        velocity ?? (isAnimating ? this.velocity : 0),
        tolerance: const Tolerance(distance: 0.0005, velocity: 0.005),
        snapToEnd: true,
      ),
    );
  }
}

/// Maps [t] through a sub-interval, for hand-placed staggers.
double span(double t, double begin, double end, [Curve curve = Curves.linear]) {
  return curve.transform(((t - begin) / (end - begin)).clamp(0.0, 1.0));
}

double mix(double a, double b, double t) => a + (b - a) * t;

/// Resistance past an edge: moves less the further you pull.
double rubber(double over, [double limit = 90]) {
  final s = over.sign;
  return s * limit * (1 - math.exp(-over.abs() / limit / 1.4));
}

bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;
