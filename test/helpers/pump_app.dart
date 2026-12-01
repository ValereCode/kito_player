import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Monte un widget du lecteur dans une app Material, à une taille fixe.
extension PumpApp on WidgetTester {
  /// Affiche [child] dans une boîte de [size] (16:9 par défaut), au centre
  /// d'un écran de téléphone en portrait.
  Future<void> pumpApp(
    Widget child, {
    Size size = const Size(400, 225),
    ThemeData? theme,
  }) {
    view
      ..physicalSize = const Size(1080, 1920)
      ..devicePixelRatio = 3;
    addTearDown(view.reset);
    return pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Center(
            child: SizedBox.fromSize(size: size, child: child),
          ),
        ),
      ),
    );
  }
}
