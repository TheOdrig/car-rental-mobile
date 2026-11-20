import 'package:car_rental_mobile/src/app/car_rental_app.dart';
import 'package:car_rental_mobile/src/app/router.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app shows the placeholder home screen', (tester) async {
    await tester.pumpWidget(CarRentalApp(router: buildRouter()));
    await tester.pumpAndSettle();

    expect(find.text('Car Rental'), findsOneWidget);
    expect(find.text('Browse cars soon.'), findsOneWidget);
  });
}
