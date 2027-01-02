// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:client/auth/common/role_selection_screen.dart';

void main() {
  testWidgets('role selection offers guard and visitor flows', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RoleSelectionScreen()));

    expect(find.text('Security Guard'), findsOneWidget);
    expect(find.text('Visitor'), findsOneWidget);
  });
}
