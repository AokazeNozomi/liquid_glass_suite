import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  group('GlassSlider', () {
    testWidgets(
      'updates value on drag and emits boundary feedback at endpoints',
      (tester) async {
        var value = 0.2;
        final feedback = RecordingGlassFeedback();
        await tester.pumpWidget(
          wrapApp(
            StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 260,
                child: GlassSlider(
                  value: value,
                  onChanged: (next) => setState(() => value = next),
                ),
              ),
            ),
            feedback: feedback,
          ),
        );

        await tester.drag(find.byType(GlassSlider), const Offset(120, 0));
        await tester.pumpAndSettle();
        expect(value, greaterThan(0.5));

        feedback.clear();
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(GlassSlider)),
        );
        await gesture.moveBy(const Offset(320, 0));
        await tester.pump();
        expect(value, 1.0);
        expect(feedback.events, [GlassFeedbackKind.boundary]);
        // Holding past the edge should not spam repeated boundary events.
        await gesture.moveBy(const Offset(40, 0));
        await tester.pump();
        expect(feedback.events, [GlassFeedbackKind.boundary]);
        await gesture.up();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'emits onChangeStart once per drag and onChangeEnd matching last emitted value',
      (tester) async {
        var value = 0.25;
        var starts = 0;
        double? lastChanged;
        double? endedValue;

        await tester.pumpWidget(
          wrapApp(
            StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 260,
                child: GlassSlider(
                  value: value,
                  onChangeStart: (_) => starts++,
                  onChanged: (next) {
                    lastChanged = next;
                    setState(() => value = next);
                  },
                  onChangeEnd: (next) => endedValue = next,
                ),
              ),
            ),
          ),
        );

        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(GlassSlider)),
        );
        await gesture.moveBy(const Offset(60, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(40, 0));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(starts, 1);
        expect(lastChanged, isNotNull);
        expect(endedValue, equals(lastChanged));
      },
    );
  });
}
