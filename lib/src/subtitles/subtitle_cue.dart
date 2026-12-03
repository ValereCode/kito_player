import 'package:flutter/foundation.dart';

/// One subtitle: [text] shown from [start] to [end].
///
/// The player reads cues from a `SubtitleTrack` with [parse]. You can also
/// parse subtitles yourself:
///
/// ```dart
/// final cues = SubtitleCue.parse(await File('episode.srt').readAsString());
/// final now = SubtitleCue.at(cues, const Duration(seconds: 12));
/// ```
@immutable
class SubtitleCue {
  /// Creates a cue showing [text] from [start] to [end].
  const new({required this.start, required this.end, required this.text});

  /// When the cue appears.
  final Duration start;

  /// When the cue disappears.
  final Duration end;

  /// Text of the cue, without markup. Lines are separated by `\n`.
  final String text;

  /// Whether the cue shows at [position].
  bool contains(Duration position) => position >= start && position < end;

  /// Reads SubRip (`.srt`) or WebVTT (`.vtt`) subtitles, told apart by the
  /// `WEBVTT` header. Cues come out sorted by [start].
  ///
  /// Markup such as `<i>` or `{\an8}` is removed, and blocks that cannot be
  /// read are skipped.
  static List<SubtitleCue> parse(String source) {
    final text = _normalize(source);
    return text.startsWith('WEBVTT') ? parseWebVtt(text) : parseSrt(text);
  }

  /// Reads SubRip (`.srt`) subtitles. See [parse].
  static List<SubtitleCue> parseSrt(String source) =>
      _parseBlocks(_normalize(source), webVtt: false);

  /// Reads WebVTT (`.vtt`) subtitles. Comments, styles and regions are
  /// skipped. See [parse].
  static List<SubtitleCue> parseWebVtt(String source) =>
      _parseBlocks(_normalize(source), webVtt: true);

  /// The cue of [cues], sorted by [start], that shows at [position], or
  /// `null`. Overlapping cues are merged, one text above the other.
  static SubtitleCue? at(List<SubtitleCue> cues, Duration position) {
    // Index of the first cue that starts after the position.
    var low = 0;
    var high = cues.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (cues[middle].start <= position) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    final showing = <SubtitleCue>[];
    // Overlaps are rare and short: looking a few cues back is enough.
    for (var i = low - 1; i >= 0 && i >= low - _overlapLookBack; i--) {
      if (cues[i].contains(position)) showing.insert(0, cues[i]);
    }
    if (showing.isEmpty) return null;
    if (showing.length == 1) return showing.single;
    return SubtitleCue(
      start: showing.map((cue) => cue.start).reduce(_later),
      end: showing.map((cue) => cue.end).reduce(_earlier),
      text: showing.map((cue) => cue.text).join('\n'),
    );
  }

  static const int _overlapLookBack = 8;

  static Duration _later(Duration a, Duration b) => a > b ? a : b;

  static Duration _earlier(Duration a, Duration b) => a < b ? a : b;

  static String _normalize(String source) {
    final text = source.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    return text.startsWith('﻿') ? text.substring(1) : text;
  }

  static final RegExp _blankLines = RegExp(r'\n[ \t]*\n');
  static final RegExp _timestamp = RegExp(
    r'^(?:(\d+):)?(\d{1,2}):(\d{1,2})[.,](\d{1,3})$',
  );
  static final RegExp _tag = RegExp('<[^>]*>');
  static final RegExp _assTag = RegExp(r'\{\\[^}]*\}');
  static const List<String> _skippedWebVttBlocks = [
    'WEBVTT',
    'NOTE',
    'STYLE',
    'REGION',
  ];

  static List<SubtitleCue> _parseBlocks(String text, {required bool webVtt}) {
    final cues = <SubtitleCue>[];
    for (final block in text.split(_blankLines)) {
      final lines = block
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .toList();
      if (lines.isEmpty) continue;
      if (webVtt && _skippedWebVttBlocks.any(lines.first.startsWith)) {
        continue;
      }
      final timing = lines.indexWhere((line) => line.contains('-->'));
      if (timing < 0) continue;
      final (start, end) = _parseTiming(lines[timing]);
      if (start == null || end == null || end < start) continue;
      final body = _clean(lines.skip(timing + 1).join('\n'));
      if (body.isEmpty) continue;
      cues.add(SubtitleCue(start: start, end: end, text: body));
    }
    // A stable sort: cues starting together keep their order in the file.
    final indexed = [for (var i = 0; i < cues.length; i++) (i, cues[i])]
      ..sort((a, b) {
        final byStart = a.$2.start.compareTo(b.$2.start);
        return byStart != 0 ? byStart : a.$1.compareTo(b.$1);
      });
    return List<SubtitleCue>.unmodifiable([
      for (final (_, cue) in indexed) cue,
    ]);
  }

  static (Duration?, Duration?) _parseTiming(String line) {
    final parts = line.split('-->');
    if (parts.length != 2) return (null, null);
    final endToken = parts[1].trim().split(RegExp(r'\s+')).first;
    return (_parseTimestamp(parts[0].trim()), _parseTimestamp(endToken));
  }

  static Duration? _parseTimestamp(String text) {
    final match = _timestamp.firstMatch(text);
    if (match == null) return null;
    final fraction = match.group(4)!.padRight(3, '0');
    return Duration(
      hours: int.parse(match.group(1) ?? '0'),
      minutes: int.parse(match.group(2)!),
      seconds: int.parse(match.group(3)!),
      milliseconds: int.parse(fraction),
    );
  }

  static String _clean(String text) => text
      .replaceAll(_tag, '')
      .replaceAll(_assTag, '')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&lrm;', '‎')
      .replaceAll('&rlm;', '‏')
      .replaceAll('&amp;', '&')
      .trim();

  @override
  bool operator ==(Object other) =>
      other is SubtitleCue &&
      other.start == start &&
      other.end == end &&
      other.text == text;

  @override
  int get hashCode => Object.hash(start, end, text);

  @override
  String toString() => 'SubtitleCue($start → $end: $text)';
}
