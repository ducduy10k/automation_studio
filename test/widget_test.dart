// Basic Flutter widget test for Automation Studio.
//
// Verifies that the root app widget can be built inside the required
// ProviderScope and EasyLocalization wrappers.

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:automation_studio/app/app.dart';

void main() {
  testWidgets('AutomationStudioApp builds', (WidgetTester tester) async {
    // Use a desktop-sized viewport to avoid layout overflow in the IDE
    // workbench widgets.
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en'), Locale('vi')],
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('en'),
        child: const ProviderScope(
          child: AutomationStudioApp(),
        ),
      ),
    );

    // Allow async localization/window setup to settle.
    await tester.pumpAndSettle();

    expect(find.byType(AutomationStudioApp), findsOneWidget);
  });
}
