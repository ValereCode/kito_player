/// Formats [duration] as `m:ss`, or as `h:mm:ss` when it lasts an hour or
/// more or when [withHours] is true. Negative durations read as zero.
String formatKitoDuration(Duration duration, {bool withHours = false}) {
  final safe = duration.isNegative ? Duration.zero : duration;
  final hours = safe.inHours;
  final minutes = safe.inMinutes.remainder(60);
  final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (hours > 0 || withHours) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:$seconds';
  }
  return '$minutes:$seconds';
}

/// Share of [total] reached by [value], between 0 and 1. Zero while the
/// total is unknown.
double progressFraction(Duration value, Duration total) {
  if (total <= Duration.zero) return 0;
  return (value.inMicroseconds / total.inMicroseconds).clamp(0, 1).toDouble();
}
