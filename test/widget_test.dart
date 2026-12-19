// Smoke test: the app starts in the screen of the building and can go down the tree.
// It replaces the counter test of the Flutter template. The server is FakeAcu (fake_acu.dart);
// the tests of the reload are in refresh_test.dart. Run them with: flutter test

import 'package:acs_ui/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'fake_acu.dart';

void main() {
  testWidgets('starts in the building and opens a partition and a space',
      (WidgetTester tester) async {
    final FakeAcu acu = FakeAcu();
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await http.runWithClient(() async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('Building'), findsWidgets); // title and breadcrumbs
      expect(find.text('Ground floor'), findsOneWidget); // its partition

      await tester.tap(find.text('Ground floor'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hall'));
      await tester.pumpAndSettle();

      expect(find.text('D3'), findsOneWidget);
      expect(find.text('D4'), findsOneWidget);
      expect(acu.requests,
          containsAllInOrder(<String>['get_children?building', 'get_children?ground_floor',
              'get_children?hall']));
    }, () => acu.client);
  });
}
