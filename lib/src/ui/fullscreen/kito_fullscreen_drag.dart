import 'package:flutter/widgets.dart';

/// A full-screen page that a swipe down moves, then closes or puts back.
///
/// The gesture layer drives it; the page implements it.
abstract interface class KitoFullscreenDrag {
  /// Moves the video down by [offset] logical pixels, following the finger.
  void update(double offset);

  /// Ends the swipe: the video slides out and full screen closes when
  /// [close] is true, and the video goes back in place otherwise.
  void end({required bool close});

  /// The full-screen page around [context], if any. Reading it does not
  /// make [context] depend on the page.
  static KitoFullscreenDrag? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<KitoFullscreenDragScope>()?.drag;
}

/// Gives the widgets of a full-screen page access to its [drag].
class KitoFullscreenDragScope extends InheritedWidget {
  /// Provides [drag] to [child] and its descendants.
  const new({required this.drag, required super.child, super.key});

  /// The page the swipes move.
  final KitoFullscreenDrag drag;

  @override
  bool updateShouldNotify(KitoFullscreenDragScope oldWidget) =>
      drag != oldWidget.drag;
}
