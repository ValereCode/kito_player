import 'package:flutter/foundation.dart';

/// A named part of a video, from [start] to the start of the next chapter.
///
/// List them in a `VideoSource`: the progress bar splits into segments, and
/// the current chapter's title shows next to the time.
///
/// ```dart
/// VideoSource.network(
///   url,
///   chapters: const [
///     Chapter(title: 'Intro', start: Duration.zero),
///     Chapter(title: 'The forest', start: Duration(minutes: 1, seconds: 12)),
///   ],
/// );
/// ```
@immutable
class Chapter {
  /// Creates a chapter titled [title] that starts at [start].
  const new({required this.title, required this.start});

  /// Title of the chapter.
  final String title;

  /// Where the chapter starts in the video.
  final Duration start;

  /// The chapter of [chapters] that [position] falls in, or `null` before
  /// the first one.
  ///
  /// [chapters] must be sorted by [start].
  static Chapter? at(List<Chapter> chapters, Duration position) {
    Chapter? current;
    for (final chapter in chapters) {
      if (chapter.start > position) break;
      current = chapter;
    }
    return current;
  }

  @override
  bool operator ==(Object other) =>
      other is Chapter && other.title == title && other.start == start;

  @override
  int get hashCode => Object.hash(title, start);

  @override
  String toString() => 'Chapter($title, $start)';
}
