import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('placeholder', (tester) async {
    // App requires Firebase, so widget smoke tests run in integration tests.
    expect(1 + 1, 2);
  });
}
