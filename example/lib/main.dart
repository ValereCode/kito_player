import 'package:kito_player_example/fullscreen_page.dart';
import 'package:kito_player_example/gestures_page.dart';
import 'package:kito_player_example/menus_page.dart';
import 'package:kito_player_example/next_page.dart';
import 'package:kito_player_example/overlay_page.dart';
import 'package:kito_player_example/progress_page.dart';
import 'package:kito_player_example/sources_page.dart';
import 'package:kito_player_example/subtitles_page.dart';
import 'package:kito_player_example/theme_page.dart';
import 'package:kito_player_example/vertical_page.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const KitoPlayerExampleApp());

/// Application de démonstration de kito_player.
class KitoPlayerExampleApp extends StatelessWidget {
  /// Crée l'application de démonstration.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'kito_player',
      debugShowCheckedModeBanner: false,
      // L'app suit la langue du téléphone, en français ou en anglais, et le
      // lecteur avec elle.
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('fr'), Locale('en')],
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.red,
      ),
      home: const DemoListPage(),
    );
  }
}

/// Écran d'accueil : une ligne par fonctionnalité de la v1.
///
/// Les démos pas encore écrites sont grisées et marquées « bientôt ».
class DemoListPage extends StatelessWidget {
  /// Crée l'écran d'accueil.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('kito_player')),
      body: ListView(
        children: [
          for (final demo in _demos)
            ListTile(
              enabled: demo.page != null,
              leading: Icon(demo.icon),
              title: Text(demo.title),
              subtitle: Text(demo.detail),
              trailing: demo.page == null
                  ? const Text('bientôt')
                  : const Icon(Icons.chevron_right),
              onTap: demo.page == null
                  ? null
                  : () =>
                        Navigator.of(context)
                            .push(MaterialPageRoute<void>(builder: demo.page!)),
            ),
        ],
      ),
    );
  }
}

class _Demo {
  const new({
    required this.icon,
    required this.title,
    required this.detail,
    this.page,
  });

  final IconData icon;
  final String title;
  final String detail;

  /// Écran de la démo, ou `null` tant qu'elle n'existe pas.
  final WidgetBuilder? page;
}

Widget _sourcesPage(BuildContext context) => const SourcesPage();

Widget _overlayPage(BuildContext context) => const OverlayPage();

Widget _gesturesPage(BuildContext context) => const GesturesPage();

Widget _progressPage(BuildContext context) => const ProgressPage();

Widget _fullscreenPage(BuildContext context) => const FullscreenPage();

Widget _verticalPage(BuildContext context) => const VerticalPage();

Widget _menusPage(BuildContext context) => const MenusPage();

Widget _subtitlesPage(BuildContext context) => const SubtitlesPage();

Widget _nextPage(BuildContext context) => const NextPage();

Widget _themePage(BuildContext context) => const ThemePage();

/// Les fonctionnalités « Inclus en v1 » de doc/SPEC.md.
const _demos = <_Demo>[
  _Demo(
    icon: Icons.play_circle_outline,
    title: 'Sources vidéo',
    detail: 'Réseau (MP4, HLS), fichier local et asset',
    page: _sourcesPage,
  ),
  _Demo(
    icon: Icons.touch_app_outlined,
    title: 'Overlay de contrôles',
    detail: 'Style YouTube, auto-masqué et animé',
    page: _overlayPage,
  ),
  _Demo(
    icon: Icons.swipe_outlined,
    title: 'Gestes',
    detail: 'Double-tap ±10 s, appui long ×2, luminosité, volume, recherche',
    page: _gesturesPage,
  ),
  _Demo(
    icon: Icons.linear_scale,
    title: 'Barre de progression',
    detail: 'Buffer, chapitres et vignettes d’aperçu',
    page: _progressPage,
  ),
  _Demo(
    icon: Icons.tune,
    title: 'Menus',
    detail: 'Qualité, vitesse et sous-titres en bottom sheet',
    page: _menusPage,
  ),
  _Demo(
    icon: Icons.fullscreen,
    title: 'Plein écran',
    detail: 'Rotation, sortie par glissement vers le bas',
    page: _fullscreenPage,
  ),
  _Demo(
    icon: Icons.smartphone,
    title: 'Vidéos verticales',
    detail: 'Plein écran portrait, actions et texte façon Shorts',
    page: _verticalPage,
  ),
  _Demo(
    icon: Icons.closed_caption_outlined,
    title: 'Sous-titres',
    detail: 'SRT et WebVTT stylables',
    page: _subtitlesPage,
  ),
  _Demo(
    icon: Icons.skip_next_outlined,
    title: 'Reprise et vidéo suivante',
    detail: 'Reprise de position, compte à rebours « Suivant »',
    page: _nextPage,
  ),
  _Demo(
    icon: Icons.palette_outlined,
    title: 'Thème et traductions',
    detail: 'Presets youtube, minimal et cinematic, icônes ; FR et EN',
    page: _themePage,
  ),
];
