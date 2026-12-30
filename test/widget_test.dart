import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:powers_roots_calc/main.dart';
import 'package:powers_roots_calc/storage_service.dart';

void main() {
  testWidgets('calculates powers and roots, saves history, navigates table, toggles theme', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = StorageService(useMemoryFallback: true);
    await tester.pumpWidget(PowersRootsApp(storage: storage));
    await tester.pumpAndSettle();

    // Default value is 3 -> 9 and 27
    expect(find.text('9'), findsWidgets);
    expect(find.text('27'), findsWidgets);

    // Clear and enter 64 using on-screen keypad
    await tester.tap(find.text('C'));
    await tester.pump();
    await tester.tap(find.text('6'));
    await tester.tap(find.text('4'));
    await tester.pump();

    expect(find.text('4,096'), findsWidgets);
    expect(find.text('262,144'), findsWidgets);

    // Save to history in Powers mode
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Saved 64 (Powers)'), findsOneWidget);

    // Switch to Roots mode (underroot & undercube)
    await tester.tap(find.text('Roots'));
    await tester.pumpAndSettle();
    expect(find.text('8'), findsWidgets);
    expect(find.text('4'), findsWidgets);

    // Save to history in Roots mode
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Open History tab and verify saved entries
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('n = 64'), findsNWidgets(2));

    // Open Reference Table tab and tap 27
    await tester.tap(find.text('Table'));
    await tester.pumpAndSettle();
    expect(find.text('1–100'), findsOneWidget);

    // Toggle dark theme and ensure rebuild succeeds
    await tester.tap(find.byKey(const Key('theme-toggle-btn')));
    await tester.pumpAndSettle();
    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, isNot(ThemeMode.system));
  });

  testWidgets('renders cleanly on compact phone screen without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = StorageService(useMemoryFallback: true);
    await tester.pumpWidget(PowersRootsApp(storage: storage));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Table'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
