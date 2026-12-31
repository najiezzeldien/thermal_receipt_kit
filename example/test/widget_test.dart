import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:thermal_receipt_kit_example/main.dart';

void main() {
  testWidgets(
    'certifies 9-viewport responsive matrix (280px Fold Cover to 1440px Desktop) in EN & AR',
    (tester) async {
      const viewports = <Size>[
        Size(280, 653), // Galaxy Z Fold Cover (ultra-narrow)
        Size(360, 800), // Compact Android
        Size(390, 844), // iPhone 14/15/16
        Size(430, 932), // iPhone Pro Max
        Size(673, 841), // Foldable Unfolded
        Size(768, 1024), // iPad Mini Portrait
        Size(820, 1180), // iPad Air Portrait (two-column threshold)
        Size(1024, 1366), // iPad Pro 13-inch (NavigationRail)
        Size(1440, 900), // Desktop Widescreen
      ];

      tester.view.devicePixelRatio = 1.0;
      // Simulate an Arabic host OS locale to verify English remains the strict boot default:
      tester.platformDispatcher.localesTestValue = const <Locale>[Locale('ar')];
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearLocalesTestValue();
      });

      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpWidget(const ThermalReceiptStudioApp());
      await tester.pump();

      // Boots strictly in English (LTR) default even when host OS locale is 'ar':
      expect(find.text('thermal_receipt_kit Studio'), findsOneWidget);
      expect(find.text('العربية'), findsOneWidget);
      expect(find.text('112mm'), findsOneWidget);

      // Select wide 112mm roll and verify zero assertion/overflow:
      await tester.tap(find.text('112mm'));
      await tester.pump();
      expect(tester.takeException(), isNull);

      for (final size in viewports) {
        tester.view.physicalSize = size;
        await tester.pump();
        expect(
          tester.takeException(),
          isNull,
          reason:
              'Zero overflow expected in EN at ${size.width}x${size.height}',
        );
      }

      // Switch to Arabic RTL and certify all 9 viewports + tab transitions:
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pump();
      await tester.tap(find.text('العربية'));
      await tester.pump();
      expect(find.text('استوديو thermal_receipt_kit'), findsOneWidget);

      await tester.tap(find.text('الضريبة و QR'));
      await tester.pump();
      expect(
        find.text('فاحص حقول UTF-8 TLV QR الحي (Tags 1-5)'),
        findsOneWidget,
      );

      for (final size in viewports) {
        tester.view.physicalSize = size;
        await tester.pump();
        expect(
          tester.takeException(),
          isNull,
          reason:
              'Zero overflow expected in AR at ${size.width}x${size.height}',
        );
      }
    },
  );
}
