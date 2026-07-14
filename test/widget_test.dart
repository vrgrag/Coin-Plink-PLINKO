import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:coinplinkgame/main.dart';

void main() {
  testWidgets('App boots to splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const CoinPlinkApp());
    await tester.pump();
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
