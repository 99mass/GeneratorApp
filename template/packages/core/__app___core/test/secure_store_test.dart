import 'package:__app___core/__app___core.dart';
import 'package:test/test.dart';

void main() {
  test('le coffre en mémoire range, lit, remplace et retire', () async {
    final coffre = InMemorySecureStore({'a': '1'});

    expect(await coffre.read('a'), '1');
    await coffre.write('a', '2');
    await coffre.write('b', '3');
    expect(await coffre.read('a'), '2');
    expect(coffre.values, {'a': '2', 'b': '3'});

    await coffre.delete('a');
    expect(await coffre.read('a'), isNull);
  });
}
