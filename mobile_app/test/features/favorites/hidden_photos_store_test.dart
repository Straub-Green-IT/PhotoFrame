import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/favorites/domain/hidden_photos_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('hidden photos are kept and can be shown again', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = HiddenPhotosStore(prefs: prefs);
    await store.hide('a');
    await store.hide('b');
    expect(store.count, 2);

    final again = HiddenPhotosStore(prefs: prefs);
    await again.load();
    expect(again.isHidden('a'), isTrue);

    await again.show('a');
    expect(again.isHidden('a'), isFalse);
    await again.showAll();
    expect(again.count, 0);
    final last = HiddenPhotosStore(prefs: prefs);
    await last.load();
    expect(last.count, 0);
  });
}
