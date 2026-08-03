import 'package:flutter_test/flutter_test.dart';
import 'package:somio/main.dart';

void main() {
  testWidgets(
      'login screen renders and register mode reveals the anonymous handle field',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AnonymousNearbyChatApp());

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Create your account'), findsNothing);
    expect(find.text('Anonymous handle'), findsNothing);

    await tester.tap(find.text('Don’t have an account? Sign up'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Anonymous handle'), findsOneWidget);
  });
}
