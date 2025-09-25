// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:to_do_list_app/app/app.dart';

void main() {
  testWidgets('Notes App renders and can add note', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const App());
    expect(find.text('Notes'), findsOneWidget);

    // Create note
    await tester.tap(find.byIcon(Icons.edit_note_rounded));
    await tester.pumpAndSettle();

    // Editor opened, type title and content
    await tester.enterText(find.byType(TextField).at(0), 'Test Note');
    await tester.enterText(find.byType(TextField).at(1), 'Hello world');
    await tester.tap(find.byIcon(Icons.save_rounded));
    await tester.pumpAndSettle();

    // Back on list with the new note visible
    expect(find.text('Test Note'), findsOneWidget);
  });
}
