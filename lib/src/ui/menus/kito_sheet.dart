import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_player_scope.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a menu sliding up from the bottom of the screen, above everything,
/// full screen included, with the player's theme and texts. Its handle
/// pulls it down to close it, as does a tap beside it.
///
/// It needs no Material localizations, so that it also works in apps still
/// on `package:flutter/material.dart` (see ADR 0006).
Future<T?> showKitoSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final theme = KitoPlayerTheme.of(context);
  final strings = KitoPlayerStrings.of(context);
  final systemControls = KitoPlayerScope.systemControlsOf(context);
  return Navigator.of(context, rootNavigator: true).push(
    _KitoSheetRoute<T>(
      theme: theme,
      barrierLabel: strings.closeMenu,
      builder: (context) => KitoPlayerScope(
        theme: theme,
        strings: strings,
        systemControls: systemControls,
        child: _SheetFrame(
          theme: theme,
          child: Builder(builder: builder),
        ),
      ),
    ),
  );
}

class _KitoSheetRoute<T> extends PopupRoute<T> {
  new({required this.theme, required this.barrierLabel, required this.builder});

  final KitoPlayerTheme theme;
  final WidgetBuilder builder;

  @override
  final String barrierLabel;

  @override
  Color get barrierColor => theme.sheetBarrierColor;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => theme.fadeDuration;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => builder(context);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => SlideTransition(
    position: animation.drive(
      Tween<Offset>(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).chain(CurveTween(curve: theme.curve)),
    ),
    child: child,
  );
}

/// Share of its height a menu must be pulled down by its handle to close,
/// and the speed of a flick that closes it, in logical pixels per second.
const double _closeShare = 0.25;
const double _closeVelocity = 700;

/// Rounded card floating at the bottom of the screen, no wider than
/// [KitoPlayerTheme.sheetMaxWidth], with a handle that pulls it down to
/// close it.
class _SheetFrame extends StatefulWidget {
  const new({required this.theme, required this.child});

  final KitoPlayerTheme theme;
  final Widget child;

  @override
  State<_SheetFrame> createState() => _SheetFrameState();
}

class _SheetFrameState extends State<_SheetFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pull = AnimationController.unbounded(
    vsync: this,
  );
  final GlobalKey _card = GlobalKey();

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  void _onPullUpdate(DragUpdateDetails details) {
    _pull.value = math.max(0, _pull.value + details.delta.dy);
  }

  void _onPullEnd(DragEndDetails details) {
    final height = _card.currentContext?.size?.height ?? 0;
    if (_pull.value > height * _closeShare ||
        details.velocity.pixelsPerSecond.dy > _closeVelocity) {
      // The route slides the card out from where the finger left it.
      Navigator.of(context).maybePop();
      return;
    }
    final theme = widget.theme;
    _pull.animateTo(0, duration: theme.fadeDuration, curve: theme.curve);
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        minimum: EdgeInsets.all(theme.spacing),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: theme.sheetMaxWidth,
            // Leave some of the video visible above a long menu.
            maxHeight: MediaQuery.sizeOf(context).height * 0.8,
          ),
          child: AnimatedBuilder(
            animation: _pull,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, _pull.value),
              child: child,
            ),
            child: _blur(
              theme,
              Material(
                key: _card,
                color: theme.sheetBackground,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(theme.sheetRadius),
                  side: theme.sheetBorder,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragUpdate: _onPullUpdate,
                      onVerticalDragEnd: _onPullEnd,
                      child: SizedBox(
                        width: double.infinity,
                        height: theme.spacing * 2,
                        child: Center(
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              color: theme.trackColor,
                              shape: const StadiumBorder(),
                            ),
                            child: SizedBox.fromSize(
                              size: theme.sheetHandleSize,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Flexible(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: theme.spacing),
                        child: widget.child,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Blurs what is behind [card], within its rounded shape, when the theme
  /// asks for it.
  static Widget _blur(KitoPlayerTheme theme, Widget card) {
    final sigma = theme.sheetBlurSigma;
    if (sigma <= 0) return card;
    return ClipRRect(
      borderRadius: BorderRadius.circular(theme.sheetRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: card,
      ),
    );
  }
}

/// A row of a menu: an icon or a check mark, a label, and on the right the
/// current value or a chevron. Rows and [KitoSheetHeader] let your own
/// menus look like the player's:
///
/// ```dart
/// KitoSheetRow(
///   leading: Icons.download_rounded,
///   label: 'Download',
///   value: '720p',
///   showChevron: true,
///   onTap: () => setState(() => page = MenuPage.download),
/// );
/// ```
class KitoSheetRow extends StatelessWidget {
  /// Creates a menu row showing [label].
  const new({
    required this.label,
    this.onTap,
    this.leading,
    this.value,
    this.showChevron = false,
    this.selected = false,
    super.key,
  });

  /// Text of the row.
  final String label;

  /// Called when the row is tapped.
  final VoidCallback? onTap;

  /// Icon at the start of the row.
  final IconData? leading;

  /// Current value, shown at the end of the row.
  final String? value;

  /// Whether a chevron says that the row opens another menu.
  final bool showChevron;

  /// Whether the row is the current choice: a check mark shows at its start.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final icon = selected ? theme.icons.selected : leading;
    final value = this.value;
    return Semantics(
      selected: selected,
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
                SizedBox.square(
                  dimension: theme.iconSize,
                  child: icon == null
                      ? null
                      : Icon(
                          icon,
                          color: theme.iconColor,
                          size: theme.iconSize,
                        ),
                ),
                Expanded(
                  child: Text(
                    label,
                    style: theme.sheetTextStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (value != null)
                  Text(value, style: theme.sheetValueTextStyle, maxLines: 1),
                if (showChevron)
                  Icon(
                    theme.icons.more,
                    color: theme.sheetValueTextStyle.color,
                    size: theme.iconSize,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Title row of a sub-menu, with a back button when [onBack] is set.
///
/// ```dart
/// KitoSheetHeader(
///   title: 'Download',
///   onBack: () => setState(() => page = MenuPage.main),
/// );
/// ```
class KitoSheetHeader extends StatelessWidget {
  /// Creates a header titled [title].
  const new({required this.title, this.onBack, super.key});

  /// Title of the menu.
  final String title;

  /// Goes back to the previous menu.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final onBack = this.onBack;
    return SizedBox(
      height: kMinInteractiveDimension,
      child: Row(
        children: [
          if (onBack == null)
            SizedBox(width: theme.spacing * 1.5)
          else
            IconButton(
              onPressed: onBack,
              tooltip: KitoPlayerStrings.of(context).back,
              color: theme.iconColor,
              iconSize: theme.iconSize,
              icon: Icon(theme.icons.back),
            ),
          Expanded(
            child: Text(
              title,
              style: theme.sheetTextStyle.copyWith(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
