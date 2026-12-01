import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:kito_player/src/ui/overlay/kito_state_views.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('le spinner suit le thème et s’annonce aux lecteurs d’écran', (
    tester,
  ) async {
    await tester.pumpApp(
      const KitoPlayerScope(
        theme: KitoPlayerTheme(accent: Color(0xFF00E5FF), centerIconSize: 40),
        child: Center(child: KitoLoadingIndicator()),
      ),
    );

    final spinner = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(spinner.color, const Color(0xFF00E5FF));
    expect(spinner.semanticsLabel, 'Loading video');
    expect(
      tester.getSize(find.byType(KitoLoadingIndicator)),
      const Size(40, 40),
    );
  });

  testWidgets('l’écran d’erreur explique et propose de réessayer', (
    tester,
  ) async {
    var retries = 0;
    await tester.pumpApp(
      KitoErrorView(
        error: const KitoSourceNotFoundException('missing'),
        onRetry: () => retries++,
      ),
    );

    expect(find.text('This video is unavailable.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });

  testWidgets('l’écran d’erreur se réduit dans un petit lecteur', (
    tester,
  ) async {
    await tester.pumpApp(
      KitoErrorView(
        error: const KitoNetworkException('offline'),
        onRetry: () {},
      ),
      size: const Size(160, 90),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(FittedBox), findsOneWidget);
  });
}
