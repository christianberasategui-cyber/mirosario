import 'package:flutter_test/flutter_test.dart';
import 'package:mi_rosario/main.dart';

// la clave de cada audio grabado tiene que coincidir con la de la web
void main() {
  test('clave de los textos', () {
    expect(fnv('Gloria'), '40ce53cd');
    expect(fnv('Dios te salve, María'), 'd6a9c8dc');
  });
}
