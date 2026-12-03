/// Remembers where each video was left, so that playback resumes there.
///
/// Implement it on top of your app's storage. With `shared_preferences`:
///
/// ```dart
/// class PrefsPositionStore implements KitoPositionStore {
///   PrefsPositionStore(this.prefs);
///
///   final SharedPreferences prefs;
///
///   @override
///   Future<Duration?> read(String key) async {
///     final milliseconds = prefs.getInt('kito:$key');
///     return milliseconds == null
///         ? null
///         : Duration(milliseconds: milliseconds);
///   }
///
///   @override
///   Future<void> write(String key, Duration position) async {
///     await prefs.setInt('kito:$key', position.inMilliseconds);
///   }
///
///   @override
///   Future<void> remove(String key) async {
///     await prefs.remove('kito:$key');
///   }
/// }
/// ```
///
/// Keys come from `VideoSource.resumeKey`. The controller reads the position
/// once the video is loaded, saves it on pause, regularly during playback
/// and on dispose, and removes it when the video reaches its end. Failures
/// of the store are logged and otherwise ignored: they never stop playback.
abstract interface class KitoPositionStore {
  /// Returns the position saved under [key], or `null` when there is none.
  Future<Duration?> read(String key);

  /// Saves [position] under [key].
  Future<void> write(String key, Duration position);

  /// Forgets the position saved under [key].
  Future<void> remove(String key);
}

/// A [KitoPositionStore] that keeps positions in memory, as long as the app
/// runs. Handy for demos and tests.
///
/// ```dart
/// // One store for the whole app: each video resumes where it was left.
/// final positions = KitoMemoryPositionStore();
///
/// KitoPlayerController(
///   source: VideoSource.network(url),
///   positionStore: positions,
/// );
/// ```
class KitoMemoryPositionStore implements KitoPositionStore {
  final Map<String, Duration> _positions = <String, Duration>{};

  /// Positions currently saved, by key.
  Map<String, Duration> get positions => Map.unmodifiable(_positions);

  @override
  Future<Duration?> read(String key) async => _positions[key];

  @override
  Future<void> write(String key, Duration position) async {
    _positions[key] = position;
  }

  @override
  Future<void> remove(String key) async {
    _positions.remove(key);
  }
}
