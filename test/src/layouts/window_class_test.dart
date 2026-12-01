import 'package:flutter_test/flutter_test.dart';
import 'package:pillar_ui/pillar_ui.dart';

void main() {
  test('windowClassFor maps the Material boundaries', () {
    final expected = <double, WindowClass>{
      0.0: WindowClass.compact,
      599.0: WindowClass.compact,
      600.0: WindowClass.medium,
      839.0: WindowClass.medium,
      840.0: WindowClass.expanded,
      1199.0: WindowClass.expanded,
      1200.0: WindowClass.large,
      1599.0: WindowClass.large,
      1600.0: WindowClass.extraLarge,
      1920.0: WindowClass.extraLarge,
    };
    expected.forEach((w, c) => expect(windowClassFor(w), c, reason: '$w'));
  });
}
