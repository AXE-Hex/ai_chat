import 'package:ai_chat/features/status/presentation/status_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the local AI application title', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: StatusPage()));
    expect(find.text('AI Chat Local'), findsOneWidget);
  });
}
