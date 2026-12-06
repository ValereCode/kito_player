import 'package:kito_player/kito_player.dart';

/// Big Buck Bunny en HLS : sa liste maîtresse adapte la qualité (« Auto »).
const bigBuckBunnyHls = 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8';

const _variants = 'https://test-streams.mux.dev/x36xhzz';

/// Les versions de Big Buck Bunny que liste sa liste maîtresse.
const bigBuckBunnyQualities = [
  VideoQuality(
    label: '1080p',
    url: '$_variants/url_8/193039199_mp4_h264_aac_fhd_7.m3u8',
  ),
  VideoQuality(
    label: '720p',
    url: '$_variants/url_0/193039199_mp4_h264_aac_hd_7.m3u8',
  ),
  VideoQuality(
    label: '480p',
    url: '$_variants/url_6/193039199_mp4_h264_aac_hq_7.m3u8',
  ),
  VideoQuality(
    label: '288p',
    url: '$_variants/url_4/193039199_mp4_h264_aac_7.m3u8',
  ),
  VideoQuality(
    label: '184p',
    url: '$_variants/url_2/193039199_mp4_h264_aac_ld_7.m3u8',
  ),
];

/// Sous-titres de démonstration : le film n'a pas de dialogue, ils
/// décrivent la scène. Le français est en WebVTT, l'anglais en SubRip.
const bigBuckBunnySubtitles = [
  SubtitleTrack.asset(
    label: 'Français',
    language: 'fr',
    name: 'assets/subtitles/bbb_fr.vtt',
  ),
  SubtitleTrack.asset(
    label: 'English',
    language: 'en',
    name: 'assets/subtitles/bbb_en.srt',
  ),
];

/// Chapitres approximatifs du film.
const bigBuckBunnyChapters = [
  Chapter(title: 'Ouverture', start: Duration.zero),
  Chapter(title: 'Le réveil', start: Duration(minutes: 1)),
  Chapter(
    title: 'Les trois chenapans',
    start: Duration(minutes: 2, seconds: 30),
  ),
  Chapter(title: 'La revanche se prépare', start: Duration(minutes: 5)),
  Chapter(title: 'Le piège', start: Duration(minutes: 8)),
  Chapter(title: 'Générique', start: Duration(minutes: 9, seconds: 40)),
];

/// Vignettes du film, une toutes les 10 s, extraites du flux 480p avec
/// ffmpeg : 10 colonnes de 160 × 90.
const bigBuckBunnySprite = ThumbnailSprite.asset(
  'assets/thumbnails/bbb_sprite.jpg',
  columns: 10,
  interval: Duration(seconds: 10),
);

/// Big Buck Bunny avec tout ce que les menus et la barre savent montrer.
const bigBuckBunny = VideoSource.network(
  bigBuckBunnyHls,
  title: 'Big Buck Bunny',
  qualities: bigBuckBunnyQualities,
  subtitles: bigBuckBunnySubtitles,
  chapters: bigBuckBunnyChapters,
  thumbnails: bigBuckBunnySprite,
);
