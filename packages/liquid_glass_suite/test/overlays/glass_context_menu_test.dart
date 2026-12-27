import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  group('GlassContextMenu', () {
    testWidgets(
      'long press opens actions, emits impactMedium, and invokes selection',
      (tester) async {
        var acted = false;
        final feedback = RecordingGlassFeedback();
        await tester.pumpWidget(
          wrapApp(
            GlassContextMenu(
              actions: [
                GlassContextMenuAction(
                  child: const Text('Rename'),
                  onPressed: () => acted = true,
                ),
              ],
              child: const SizedBox(
                width: 160,
                height: 44,
                child: Center(child: Text('Vault Item')),
              ),
            ),
            feedback: feedback,
          ),
        );

        await tester.longPress(find.text('Vault Item'));
        await tester.pumpAndSettle();
        expect(find.text('Rename'), findsOneWidget);
        expect(feedback.events, [GlassFeedbackKind.impactMedium]);

        await tester.tap(find.text('Rename'));
        await tester.pumpAndSettle();
        expect(acted, isTrue);
      },
    );

    testWidgets('lifting a child with a GlobalKey avoids duplicate-key crash', (
      tester,
    ) async {
      final childKey = GlobalKey();
      await tester.pumpWidget(
        wrapApp(
          GlassContextMenu(
            actions: [
              GlassContextMenuAction(
                child: const Text('Open'),
                onPressed: () {},
              ),
            ],
            child: SizedBox(
              key: childKey,
              width: 160,
              height: 44,
              child: const Center(child: Text('Keyed Item')),
            ),
          ),
        ),
      );

      await tester.longPress(find.text('Keyed Item'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Open'), findsOneWidget);

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(childKey), findsOneWidget);
    });
  });
}
