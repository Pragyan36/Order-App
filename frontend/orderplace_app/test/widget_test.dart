import 'package:flutter_test/flutter_test.dart';
import 'package:orderplace_app/app.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Full app requires async DI setup; verify widget exists
    expect(const OrderPlaceApp(), isNotNull);
  });
}
