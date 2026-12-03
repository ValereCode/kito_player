import 'dart:async';

import 'package:kito_player/src/core/chapter.dart';
import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_duration_format.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:kito_player/src/ui/menus/kito_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Title of the chapter playing, as `•  Title ›`, next to the time. A tap
/// opens the [KitoChaptersSheet].
///
/// It shows nothing when the source has no chapters, and rebuilds only when
/// the chapter changes.
///
/// ```dart
/// Row(
///   children: [
///     KitoTimeLabel(controller: controller),
///     KitoChapterLabel(controller: controller),
///   ],
/// );
/// ```
class KitoChapterLabel extends StatelessWidget {
  /// Shows the current chapter of [controller]'s video.
  const new({required this.controller, super.key});

  /// The controller whose chapter is shown.
  final KitoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    final chapters = controller.source.chapters;
    if (chapters.isEmpty) return const SizedBox.shrink();
    final theme = KitoPlayerTheme.of(context);
    return KitoValueSelector<KitoPlayerValue, Chapter?>(
      listenable: controller,
      selector: (value) => Chapter.at(chapters, value.position),
      builder: (context, chapter) {
        if (chapter == null) return const SizedBox.shrink();
        return Semantics(
          button: true,
          label: KitoPlayerStrings.of(context).chapters,
          child: InkWell(
            onTap: () => unawaited(
              KitoChaptersSheet.show(context, controller: controller),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: kMinInteractiveDimension,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: theme.spacing / 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        '•  ${chapter.title}',
                        style: theme.timeTextStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      theme.icons.more,
                      color: theme.iconColor,
                      size: theme.iconSize,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Menu listing the chapters of the video with their start times. A tap
/// moves playback to the chapter and closes the menu; the chapter playing
/// stands out in the accent color.
///
/// `KitoChapterLabel` opens it; open it from your own button with
/// [KitoChaptersSheet.show]:
///
/// ```dart
/// IconButton(
///   icon: const Icon(Icons.list_rounded),
///   onPressed: () => KitoChaptersSheet.show(context, controller: controller),
/// );
/// ```
class KitoChaptersSheet extends StatelessWidget {
  /// Creates the chapters menu of [controller].
  const new({required this.controller, super.key});

  /// The controller whose chapters are listed.
  final KitoPlayerController controller;

  /// Opens the chapters menu of [controller] at the bottom of the screen.
  /// The future completes when it closes.
  static Future<void> show(
    BuildContext context, {
    required KitoPlayerController controller,
  }) => showKitoSheet<void>(
    context,
    builder: (context) => KitoChaptersSheet(controller: controller),
  );

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final chapters = controller.source.chapters;
    final withHours = controller.value.duration.inHours > 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        KitoSheetHeader(title: KitoPlayerStrings.of(context).chapters),
        Flexible(
          child: KitoValueSelector<KitoPlayerValue, Chapter?>(
            listenable: controller,
            selector: (value) => Chapter.at(chapters, value.position),
            builder: (context, current) => ListView(
              shrinkWrap: true,
              children: [
                for (final chapter in chapters)
                  _ChapterRow(
                    chapter: chapter,
                    time: formatKitoDuration(
                      chapter.start,
                      withHours: withHours,
                    ),
                    current: chapter == current,
                    onTap: () {
                      unawaited(controller.seekTo(chapter.start));
                      Navigator.of(context).pop();
                    },
                    theme: theme,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const new({
    required this.chapter,
    required this.time,
    required this.current,
    required this.onTap,
    required this.theme,
  });

  final Chapter chapter;
  final String time;
  final bool current;
  final VoidCallback onTap;
  final KitoPlayerTheme theme;

  @override
  Widget build(BuildContext context) {
    final color = current ? theme.accent : null;
    return Semantics(
      selected: current,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: theme.spacing * 1.5),
            child: Row(
              spacing: theme.spacing * 1.5,
              children: [
                Text(time, style: theme.timeTextStyle.copyWith(color: color)),
                Expanded(
                  child: Text(
                    chapter.title,
                    style: theme.sheetTextStyle.copyWith(color: color),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
