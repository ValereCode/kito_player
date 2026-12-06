import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

void main() {
  Color? iconColor(WidgetTester tester, IconData icon) => tester
      .widget<RichText>(
        find.descendant(of: find.byIcon(icon), matching: find.byType(RichText)),
      )
      .text
      .style
      ?.color;

  TextStyle? labelStyle(WidgetTester tester, String label) =>
      tester.renderObject<RenderParagraph>(find.text(label)).text.style;

  testWidgets('montre l’icône sur un rond, le libellé dessous, et répond au '
      'toucher', (tester) async {
    var taps = 0;
    await tester.pumpApp(
      Center(
        child: KitoSideAction(
          icon: const Icon(Icons.share),
          label: 'Partager',
          onPressed: () => taps++,
        ),
      ),
    );

    final icon = tester.getRect(find.byIcon(Icons.share));
    final label = tester.getRect(find.text('Partager'));
    expect(label.top, greaterThan(icon.bottom));
    expect(label.center.dx, closeTo(icon.center.dx, 1));

    await tester.tap(find.byIcon(Icons.share));
    expect(taps, 1);
  });

  testWidgets('prend son fond, sa taille et ses styles dans le thème', (
    tester,
  ) async {
    const theme = KitoPlayerTheme(
      iconColor: Color(0xFFFFEB3B),
      sideActionBackground: Color(0xFF123456),
      sideActionIconSize: 40,
      sideActionTextStyle: TextStyle(fontSize: 17),
    );
    await tester.pumpApp(
      KitoPlayerScope(
        theme: theme,
        child: Center(
          child: KitoSideAction(
            icon: const Icon(Icons.share),
            label: 'Partager',
            onPressed: () {},
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byIcon(Icons.share)), const Size.square(40));
    expect(iconColor(tester, Icons.share), theme.iconColor);
    expect(labelStyle(tester, 'Partager')?.fontSize, 17);
    final background = tester.widget<Material>(
      find.descendant(
        of: find.byType(IconButton),
        matching: find.byType(Material),
      ),
    );
    expect(background.color, theme.sideActionBackground);
  });

  testWidgets('sans onPressed, il est estompé, garde son rond, et le toucher '
      'ne fait rien', (tester) async {
    const theme = KitoPlayerTheme();
    await tester.pumpApp(
      const Center(
        child: KitoSideAction(
          icon: Icon(Icons.download),
          label: 'Télécharger',
          onPressed: null,
        ),
      ),
    );

    expect(iconColor(tester, Icons.download), theme.trackColor);
    expect(labelStyle(tester, 'Télécharger')?.color, theme.trackColor);
    final background = tester.widget<Material>(
      find.descendant(
        of: find.byType(IconButton),
        matching: find.byType(Material),
      ),
    );
    expect(background.color, theme.sideActionBackground);
    await tester.tap(find.byIcon(Icons.download));
    expect(tester.takeException(), isNull);
  });

  testWidgets('un long libellé tient sur une ligne, sans s’étaler', (
    tester,
  ) async {
    const label = 'Enregistré dans la galerie de photos';
    await tester.pumpApp(
      Center(
        child: KitoSideAction(
          icon: const Icon(Icons.download),
          label: label,
          onPressed: () {},
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.renderObject<RenderParagraph>(find.text(label)).didExceedMaxLines,
      isTrue,
    );
    // Le rond de 48 px et un espacement de chaque côté.
    expect(tester.getSize(find.text(label)).width, lessThanOrEqualTo(72));
  });

  testWidgets('garde la même largeur quel que soit son libellé', (
    tester,
  ) async {
    await tester.pumpApp(
      const Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            KitoSideAction(
              icon: Icon(Icons.download),
              label: 'Télécharger',
              onPressed: null,
            ),
            KitoSideAction(
              icon: Icon(Icons.check),
              label: 'OK',
              onPressed: null,
            ),
          ],
        ),
      ),
    );

    final download = tester.getSize(find.byType(KitoSideAction).first);
    final ok = tester.getSize(find.byType(KitoSideAction).last);
    // Le rond de 48 px et un espacement de chaque côté.
    expect(download.width, 72);
    expect(ok.width, download.width);
  });

  testWidgets('les lecteurs d’écran l’annoncent une seule fois, comme un '
      'bouton nommé par son libellé', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpApp(
      Center(
        child: KitoSideAction(
          icon: const Icon(Icons.share),
          label: 'Partager',
          onPressed: () {},
        ),
      ),
    );

    expect(
      tester.getSemantics(find.byType(IconButton)),
      isSemantics(tooltip: 'Partager', isButton: true),
    );
    // Le libellé affiché sous l'icône n'est pas relu une seconde fois.
    expect(find.bySemanticsLabel('Partager'), findsNothing);
    semantics.dispose();
  });
}
