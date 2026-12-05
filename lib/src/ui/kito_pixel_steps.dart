import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// How many device pixels span [width].
///
/// A bar that tracks the position selects its progress in these steps, so
/// that it rebuilds when it moves by a pixel rather than at every position
/// update: about once a second for a ten-minute video, instead of ten times.
/// Falls back to 1000 steps while the width is unknown.
int kitoPixelSteps(BuildContext context, double width) {
  if (!width.isFinite || width <= 0) return 1000;
  final ratio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
  return math.max(1, (width * ratio).round());
}
