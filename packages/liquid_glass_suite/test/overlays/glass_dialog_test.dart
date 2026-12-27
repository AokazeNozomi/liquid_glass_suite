import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

void main() {
  group('GlassDialog & showGlassConfirmationDialog', () {
    testWidgets('shows GlassDialog and returns action result', (tester) async {
      bool? result;
      await tester.pumpWidget(
        wrapApp(
          Builder(
            builder: (context) => GlassButton(
              label: 'Open Dialog',
              onTap: () async {
                result = await GlassDialog.show<bool>(
                  context: context,
                  title: 'Lock Box?',
                  message: 'Keys will be cleared from memory.',
                  actions: [
                    GlassDialogAction(
                      label: 'Cancel',
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                    GlassDialogAction(
                      label: 'Lock',
                      isPrimary: true,
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();
      expect(find.text('Lock Box?'), findsOneWidget);

      await tester.tap(find.text('Lock'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows centered confirmation dialog and triggers action', (
      tester,
    ) async {
      var confirmed = false;
      await tester.pumpWidget(
        wrapApp(
          Builder(
            builder: (context) => GlassButton(
              label: 'Confirm',
              onTap: () => showGlassConfirmationDialog(
                context: context,
                title: 'Delete Item',
                actions: [
                  GlassConfirmationDialogAction(
                    label: 'Delete',
                    isDestructive: true,
                    onPressed: () => confirmed = true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(confirmed, isTrue);
    });

    testWidgets('shows morphed confirmation menu from morphFromRect', (
      tester,
    ) async {
      var exported = false;
      await tester.pumpWidget(
        wrapApp(
          Builder(
            builder: (context) => GlassButton(
              label: 'Morph Confirm',
              onTap: () => showGlassConfirmationDialog(
                context: context,
                morphFromRect: const Rect.fromLTWH(200, 200, 12, 12),
                actions: [
                  GlassConfirmationDialogAction(
                    label: 'Export',
                    onPressed: () => exported = true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Morph Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Export'), findsOneWidget);

      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();
      expect(exported, isTrue);
    });
  });
}
