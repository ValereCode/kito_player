import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/src/ui/kito_duration_format.dart';

void main() {
  test('formatKitoDuration écrit m:ss, ou h:mm:ss au-delà d’une heure', () {
    expect(formatKitoDuration(Duration.zero), '0:00');
    expect(formatKitoDuration(const Duration(seconds: 83)), '1:23');
    expect(
      formatKitoDuration(const Duration(minutes: 10, seconds: 45)),
      '10:45',
    );
    expect(
      formatKitoDuration(const Duration(hours: 1, minutes: 2, seconds: 3)),
      '1:02:03',
    );
    expect(
      formatKitoDuration(
        const Duration(minutes: 5, seconds: 10),
        withHours: true,
      ),
      '0:05:10',
    );
    expect(formatKitoDuration(const Duration(seconds: -4)), '0:00');
  });

  test('progressFraction reste entre 0 et 1, et vaut 0 sans durée', () {
    const total = Duration(minutes: 2);

    expect(progressFraction(const Duration(seconds: 30), total), 0.25);
    expect(progressFraction(const Duration(minutes: 3), total), 1);
    expect(progressFraction(const Duration(seconds: -1), total), 0);
    expect(progressFraction(const Duration(seconds: 30), Duration.zero), 0);
  });
}
