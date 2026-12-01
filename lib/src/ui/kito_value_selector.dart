import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Rebuilds only when the part of [listenable] picked by [selector] changes.
///
/// The player state changes several times per second during playback. A
/// widget that only shows the status selects it, and does not rebuild on
/// position updates.
class KitoValueSelector<T, S> extends StatefulWidget {
  /// Builds [builder] with `selector(listenable.value)`, again each time
  /// that selection changes.
  const new({
    required this.listenable,
    required this.selector,
    required this.builder,
    super.key,
  });

  /// The value to watch.
  final ValueListenable<T> listenable;

  /// Picks the part of the value that matters to [builder]. Selections are
  /// compared with `==`.
  final S Function(T value) selector;

  /// Builds the widget from the current selection.
  final Widget Function(BuildContext context, S selection) builder;

  @override
  State<KitoValueSelector<T, S>> createState() =>
      _KitoValueSelectorState<T, S>();
}

class _KitoValueSelectorState<T, S> extends State<KitoValueSelector<T, S>> {
  late S _selection;

  @override
  void initState() {
    super.initState();
    _selection = widget.selector(widget.listenable.value);
    widget.listenable.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(KitoValueSelector<T, S> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.listenable, widget.listenable)) {
      oldWidget.listenable.removeListener(_onChanged);
      widget.listenable.addListener(_onChanged);
    }
    _selection = widget.selector(widget.listenable.value);
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    final selection = widget.selector(widget.listenable.value);
    if (selection != _selection) setState(() => _selection = selection);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _selection);
}
