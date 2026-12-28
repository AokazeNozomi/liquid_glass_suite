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

    testWidgets('mirrors tap hit-testing, drag delta, and thumb in RTL', (
      tester,
    ) async {
      var selected = 0;
      await tester.pumpWidget(
        wrapApp(
          Directionality(
            textDirection: TextDirection.rtl,
            child: StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 300,
                child: GlassSegmentedControl(
                  segments: const [
                    GlassSegment(label: 'First'),
                    GlassSegment(label: 'Second'),
                    GlassSegment(label: 'Third'),
                  ],
                  selectedIndex: selected,
                  onSegmentSelected: (i) => setState(() => selected = i),
                ),
              ),
            ),
          ),
        ),
      );

      final rect = tester.getRect(find.byType(GlassSegmentedControl));
      final thumbAtZero = tester.getRect(find.byType(GlassLensThumb));
      expect(thumbAtZero.center.dx, greaterThan(rect.center.dx));

      // Tapping the left side in RTL selects the last segment (index 2).
      await tester.tapAt(Offset(rect.left + 30, rect.center.dy));
      await tester.pumpAndSettle();
      expect(selected, 2);

      // Tapping the right side in RTL selects index 0.
      await tester.tapAt(Offset(rect.right - 30, rect.center.dy));
      await tester.pumpAndSettle();
      expect(selected, 0);

      // Dragging left in RTL advances from index 0 toward index 1/2.
      await tester.drag(
        find.byType(GlassSegmentedControl),
        const Offset(-140, 0),
      );
      await tester.pumpAndSettle();
      expect(selected, greaterThan(0));
    });

    testWidgets(
      'supports small borderRadius, avoids spurious pan-start haptic, and snaps back if parent ignores onSegmentSelected',
      (tester) async {
        for (final radius in [2.0, 0.0]) {
          await tester.pumpWidget(
            wrapApp(
              SizedBox(
                width: 300,
                child: GlassSegmentedControl(
                  segments: const [
                    GlassSegment(label: 'A'),
                    GlassSegment(label: 'B'),
                    GlassSegment(label: 'C'),
                  ],
                  selectedIndex: 0,
                  borderRadius: radius,
                  onSegmentSelected: (_) {},
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull);
        }

        final feedback = RecordingGlassFeedback();
        final calls = <int>[];
        await tester.pumpWidget(
          wrapApp(
            SizedBox(
              width: 300,
              child: GlassSegmentedControl(
                segments: const [
                  GlassSegment(label: 'A'),
                  GlassSegment(label: 'B'),
                  GlassSegment(label: 'C'),
                ],
                selectedIndex: 0,
                onSegmentSelected: calls.add,
              ),
            ),
            feedback: feedback,
          ),
        );

        final rect = tester.getRect(find.byType(GlassSegmentedControl));
        final initialLeft = tester.getRect(find.byType(GlassLensThumb)).left;

        final smallDrag = await tester.startGesture(
          Offset(rect.right - 25, rect.center.dy),
        );
        await smallDrag.moveBy(const Offset(24, 0));
        await tester.pump();
        expect(feedback.events, isEmpty);
        await smallDrag.up();
        await tester.pumpAndSettle();
        expect(calls, isEmpty);

        await tester.drag(
          find.byType(GlassSegmentedControl),
          const Offset(200, 0),
        );
        await tester.pumpAndSettle();
        expect(calls, [2]);
        expect(
          tester.getRect(find.byType(GlassLensThumb)).left,
          closeTo(initialLeft, 1.5),
        );

        // Post-accept PointerCancelEvent mid-scrub must snap back without committing.
        calls.clear();
        final cancelDrag = await tester.startGesture(rect.center);
        await cancelDrag.moveBy(const Offset(24, 0));
        await tester.pump();
        await cancelDrag.moveBy(const Offset(100, 0));
        await tester.pump();
        expect(
          tester.getRect(find.byType(GlassLensThumb)).left,
          greaterThan(initialLeft + 40),
        );
        await cancelDrag.cancel();
        await tester.pumpAndSettle();
        expect(calls, isEmpty);
        expect(
          tester.getRect(find.byType(GlassLensThumb)).left,
          closeTo(initialLeft, 1.5),
        );
      },
    );

    testWidgets(
      'handles multi-touch drag handoff cancellation and valid completion',
      (tester) async {
        var selected = 0;
        final calls = <int>[];
        await tester.pumpWidget(
          wrapApp(
            StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 300,
                child: GlassSegmentedControl(
                  segments: const [
                    GlassSegment(label: 'A'),
                    GlassSegment(label: 'B'),
                    GlassSegment(label: 'C'),
                  ],
                  selectedIndex: selected,
                  onSegmentSelected: (index) {
                    calls.add(index);
                    setState(() => selected = index);
                  },
                ),
              ),
            ),
          ),
        );

        final center = tester.getCenter(find.byType(GlassSegmentedControl));
        final initialLeft = tester.getRect(find.byType(GlassLensThumb)).left;

        // Scenario A: p1 lifts, then p2 cancels -> must not commit.
        final p1A = await tester.startGesture(center);
        await p1A.moveBy(const Offset(24, 0));
        await tester.pump();
        final p2A = await tester.startGesture(center + const Offset(10, 0));
        await p2A.moveBy(const Offset(100, 0));
        await tester.pump();
        await p1A.up();
        await tester.pump();
        await p2A.cancel();
        await tester.pumpAndSettle();
        expect(selected, 0);
        expect(calls, isEmpty);
        expect(
          tester.getRect(find.byType(GlassLensThumb)).left,
          closeTo(initialLeft, 1.5),
        );

        // Scenario B: p1 cancels, then p2 lifts cleanly -> must commit.
        final p1B = await tester.startGesture(center);
        await p1B.moveBy(const Offset(24, 0));
        await tester.pump();
        final p2B = await tester.startGesture(center + const Offset(10, 0));
        await p2B.moveBy(const Offset(100, 0));
        await tester.pump();
        await p1B.cancel();
        await tester.pump();
        await p2B.up();
        await tester.pumpAndSettle();
        expect(selected, greaterThan(0));
        expect(calls, [selected]);
      },
    );
  });
}
