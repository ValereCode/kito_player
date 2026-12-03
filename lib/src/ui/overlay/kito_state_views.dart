import 'package:kito_player/src/core/kito_player_exception.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Thin spinner shown while the video loads or waits for data.
///
/// ```dart
/// KitoPlayer(
///   controller: controller,
///   loadingBuilder: (context, controller) => Stack(
///     fit: StackFit.expand,
///     children: [
///       Image.network(posterUrl, fit: BoxFit.cover),
///       const Center(child: KitoLoadingIndicator()),
///     ],
///   ),
/// );
/// ```
class KitoLoadingIndicator extends StatelessWidget {
  /// Creates the spinner, styled by the [KitoPlayerTheme] in effect.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    return SizedBox.square(
      dimension: theme.centerIconSize,
      child: CircularProgressIndicator(
        color: theme.accent,
        strokeWidth: theme.spinnerStrokeWidth,
        semanticsLabel: KitoPlayerStrings.of(context).loading,
      ),
    );
  }
}

/// Default error screen: what went wrong, and a button to try again.
///
/// It scales down to fit small players instead of overflowing.
///
/// ```dart
/// KitoPlayer(
///   controller: controller,
///   errorBuilder: (context, controller) => Column(
///     mainAxisAlignment: MainAxisAlignment.center,
///     children: [
///       KitoErrorView(
///         error: controller.value.error!,
///         onRetry: controller.retry,
///       ),
///       TextButton(onPressed: reportProblem, child: const Text('Report')),
///     ],
///   ),
/// );
/// ```
class KitoErrorView extends StatelessWidget {
  /// Describes [error], and calls [onRetry] when the user asks to try again.
  const new({required this.error, required this.onRetry, super.key});

  /// The failure to describe.
  final KitoPlayerException error;

  /// Called by the retry button.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final strings = KitoPlayerStrings.of(context);
    final content = Padding(
      padding: EdgeInsets.all(theme.spacing),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: theme.spacing,
        children: [
          Icon(
            theme.icons.error,
            color: theme.iconColor,
            size: theme.centerIconSize,
          ),
          Text(
            strings.errorMessage(error),
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.textColor),
          ),
          TextButton.icon(
            onPressed: onRetry,
            style: TextButton.styleFrom(foregroundColor: theme.textColor),
            icon: Icon(theme.icons.retry, size: theme.iconSize),
            label: Text(strings.retry),
          ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: constraints.hasBoundedWidth
              ? SizedBox(width: constraints.maxWidth, child: content)
              : content,
        ),
      ),
    );
  }
}
