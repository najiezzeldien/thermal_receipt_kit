import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:thermal_receipt_kit_example/main.dart';

void main() {
  testWidgets(
    'renders interactive bilingual studio across desktop split-pane and mobile viewports',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const ThermalReceiptStudioApp());
      await tester.pump();

      expect(find.text('thermal_receipt_kit Studio'), findsOneWidget);
      expect(find.text('BiDi POS Receipt'), findsOneWidget);

      // Switch to Arabic RTL:
      await tester.tap(find.text('العربية'));
      await tester.pump();
      expect(find.text('استوديو thermal_receipt_kit'), findsOneWidget);

      // Navigate to Tax & TLV QR tab:
      await tester.tap(find.text('الضريبة وTLV QR'));
      await tester.pump();
      expect(
        find.text('فاحص حقول UTF-8 TLV QR الحي (Tags 1-5)'),
        findsOneWidget,
      );

      // Verify compact mobilephone viewport renders without overflow:
      tester.view.physicalSize = const Size(390, 844);
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
