import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  group('GlassSwitch', () {
    testWidgets('toggles on tap and horizontal drag with feedback', (
      tester,
    ) async {
      var value = false;
      final feedback = RecordingGlassFeedback();
      await tester.pumpWidget(
        wrapApp(
          StatefulBuilder(
            builder: (context, setState) => GlassSwitch(
              value: value,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
          feedback: feedback,
        ),
      );

      await tester.tap(find.byType(GlassSwitch));
      await tester.pumpAndSettle();
      expect(value, isTrue);
      expect(feedback.events, [GlassFeedbackKind.toggle]);

      await tester.drag(find.byType(GlassSwitch), const Offset(-45, 0));
      await tester.pumpAndSettle();
      expect(value, isFalse);
      expect(feedback.events, [
        GlassFeedbackKind.toggle,
        GlassFeedbackKind.toggle,
      ]);
    });
  });
}
