import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/Widgets/pakistan_location_fields.dart';
import 'package:roshan_khet/Auth/Screens/ProfileCompletionScreen.dart';

void main() {
  testWidgets('province change clears district and city and filters districts', (tester) async {
    final province = TextEditingController(text: 'Punjab');
    final district = TextEditingController(text: 'Lahore');
    final city = TextEditingController(text: 'Lahore');
    addTearDown(() { province.dispose(); district.dispose(); city.dispose(); });
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Form(
      child: PakistanLocationFields(province: province, district: district, city: city),
    ))));
    final picker = find.byType(DropdownButtonFormField<String>).first;
    await tester.tap(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sindh').last);
    await tester.pumpAndSettle();
    expect(province.text, 'Sindh');
    expect(district.text, isEmpty);
    expect(city.text, isEmpty);
    final districts = tester.widget<DropdownButtonFormField<String>>(
      find.byType(DropdownButtonFormField<String>).last,
    );
    // The old district must no longer be selectable.
    await tester.tap(find.byWidget(districts));
    await tester.pumpAndSettle();
    expect(find.text('Lahore'), findsNothing);
    expect(find.text('Badin'), findsWidgets);
  });

  testWidgets('completion rejects a missing role and invalid required values without requests', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProfileCompletionScreen(role: '')));
    final button = find.widgetWithText(ElevatedButton, 'Save & Continue');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Select your role'), findsOneWidget);
    expect(find.text('Select a district in your province'), findsOneWidget);
  });
}
