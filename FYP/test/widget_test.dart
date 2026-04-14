import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chan/pages/welcome_page.dart';

void main() {
  testWidgets('WelcomePage displays correct UI elements', (WidgetTester tester) async {
    // 1. Build only the WelcomePage (not the whole MyApp)
    await tester.pumpWidget(
      const MaterialApp(
        home: WelcomePage(),
      ),
    );

    // 2. Look for the instruction text
    expect(find.text('Tap icon to enter'), findsOneWidget);
    
    // 3. Verify that the app icon is present
    expect(find.byType(Image), findsOneWidget);
    
    // 4. Verify the page layout (Center widget)
    expect(find.byType(Center), findsOneWidget);
  });
}
