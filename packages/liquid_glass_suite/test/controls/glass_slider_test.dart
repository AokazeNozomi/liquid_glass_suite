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

    testWidgets(
      'mirrors tap coordinates in RTL and avoids Opacity when disabled',
      (tester) async {
        var value = 0.5;
        await tester.pumpWidget(
          wrapApp(
            Directionality(
              textDirection: TextDirection.rtl,
              child: StatefulBuilder(
                builder: (context, setState) => SizedBox(
                  width: 260,
                  child: GlassSlider(
                    value: value,
                    onChanged: (next) => setState(() => value = next),
                  ),
                ),
              ),
            ),
          ),
        );

        final rect = tester.getRect(find.byType(GlassSlider));
        await tester.tapAt(Offset(rect.right - 8, rect.center.dy));
        await tester.pumpAndSettle();
        expect(value, closeTo(0.0, 0.05));

        await tester.tapAt(Offset(rect.left + 8, rect.center.dy));
        await tester.pumpAndSettle();
        expect(value, closeTo(1.0, 0.05));

        await tester.pumpWidget(
          wrapApp(
            const SizedBox(
              width: 260,
              child: GlassSlider(value: 0.4, onChanged: null),
            ),
          ),
        );
        expect(find.byType(Opacity), findsNothing);
      },
    );

    testWidgets('uses calibrated iOS 27.2 thumb dimensions', (tester) async {
      await tester.pumpWidget(
        wrapApp(
          const SizedBox(
            width: 300,
            child: GlassSlider(value: 0.45, onChanged: _noop),
          ),
        ),
      );
      final thumb = tester.getSize(find.byType(GlassLensThumb));
      expect(thumb.width, 37.0);
      expect(thumb.height, 24.0);
    });
  });
}

void _noop(double _) {}
