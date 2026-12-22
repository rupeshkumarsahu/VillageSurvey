import 'package:flutter_test/flutter_test.dart';
import 'package:village_survey/main.dart';

void main() {
  testWidgets('Village Survey dashboard loads', (tester) async {
    await tester.pumpWidget(const VillageSurveyApp());

    await tester.pumpAndSettle();

    expect(find.text('Village Survey'), findsOneWidget);
    expect(find.text('Welcome!'), findsOneWidget);
    expect(find.text('Households'), findsOneWidget);
  });
}
