import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';

class _Notifier extends ChangeNotifier implements ValueListenable<(int, int)> {
  new(this._value);

  (int, int) _value;

  @override
  (int, int) get value => _value;

  set value((int, int) next) {
    _value = next;
    notifyListeners();
  }

  bool get listened => hasListeners;
}

void main() {
  late List<int> builds;

  Widget selector(ValueListenable<(int, int)> listenable) {
    return KitoValueSelector<(int, int), int>(
      listenable: listenable,
      selector: (value) => value.$1,
      builder: (context, selection) {
        builds.add(selection);
        return Text('$selection', textDirection: TextDirection.ltr);
      },
    );
  }

  setUp(() => builds = <int>[]);

  testWidgets('ne reconstruit que si la sélection change', (tester) async {
    final notifier = _Notifier((0, 0));
    addTearDown(notifier.dispose);
    await tester.pumpWidget(selector(notifier));

    notifier.value = (0, 1);
    await tester.pump();
    expect(builds, [0]);

    notifier.value = (2, 1);
    await tester.pump();
    expect(builds, [0, 2]);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('suit une nouvelle source et lâche l’ancienne', (tester) async {
    final first = _Notifier((1, 0));
    final second = _Notifier((5, 0));
    addTearDown(first.dispose);
    addTearDown(second.dispose);

    await tester.pumpWidget(selector(first));
    await tester.pumpWidget(selector(second));
    expect(first.listened, isFalse);
    expect(second.listened, isTrue);
    expect(find.text('5'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    expect(second.listened, isFalse);
  });
}
