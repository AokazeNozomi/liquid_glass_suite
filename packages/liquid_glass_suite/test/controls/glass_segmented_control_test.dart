import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  group('GlassSegmentedControl', () {
    testWidgets(
      'selects segments on tap and pan drag with single feedback per change',
      (tester) async {
        var selected = 0;
        final feedback = RecordingGlassFeedback();
        await tester.pumpWidget(
          wrapApp(
            StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 300,
                child: GlassSegmentedControl(
                  segments: const [
                    GlassSegment(label: 'All'),
                    GlassSegment(label: 'Photos'),
                    GlassSegment(label: 'Video'),
                  ],
                  selectedIndex: selected,
                  onSegmentSelected: (i) => setState(() => selected = i),
                ),
              ),
            ),
            feedback: feedback,
          ),
        );

        await tester.tap(find.text('Photos'));
        await tester.pumpAndSettle();
        expect(selected, 1);
        expect(feedback.events, [GlassFeedbackKind.selection]);

        feedback.clear();
        await tester.drag(
          find.byType(GlassSegmentedControl),
          const Offset(140, 0),
        );
        await tester.pumpAndSettle();
        expect(selected, 2);
        expect(feedback.events, [GlassFeedbackKind.selection]);
      },
    );

    testWidgets('syncs thumb cleanly when parent updates selectedIndex', (
      tester,
    ) async {
      var selected = 0;
      late StateSetter updateParent;
      await tester.pumpWidget(
        wrapApp(
          StatefulBuilder(
            builder: (context, setState) {
              updateParent = setState;
              return SizedBox(
                width: 300,
                child: GlassSegmentedControl(
                  segments: const [
                    GlassSegment(label: 'A'),
                    GlassSegment(label: 'B'),
                    GlassSegment(label: 'C'),
                  ],
                  selectedIndex: selected,
                  onSegmentSelected: (i) => setState(() => selected = i),
                ),
              );
            },
          ),
        ),
      );

      final initialThumbLeft = tester.getRect(find.byType(GlassLensThumb)).left;
      updateParent(() => selected = 2);
      await tester.pumpAndSettle();
      final updatedThumbLeft = tester.getRect(find.byType(GlassLensThumb)).left;
      expect(updatedThumbLeft, greaterThan(initialThumbLeft + 100));
    });

    testWidgets('renders cleanly in solid surface mode', (tester) async {
      await tester.pumpWidget(
        wrapApp(
          InheritedGlassSurfaceStyle(
            surfaceStyle: GlassSurfaceStyle.solid,
            child: SizedBox(
              width: 240,
              child: GlassSegmentedControl(
                segments: const [
                  GlassSegment(label: 'Day'),
                  GlassSegment(label: 'Night'),
                ],
                selectedIndex: 0,
                onSegmentSelected: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(find.byType(GlassContainer), findsNothing);
      expect(find.text('Night'), findsOneWidget);
    });
  });
}
