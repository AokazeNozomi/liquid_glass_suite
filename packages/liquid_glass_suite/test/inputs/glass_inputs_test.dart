import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../test_harness.dart';

void main() {
  group('Inputs & Grouped Sections', () {
    testWidgets('GlassSearchBar shows clear button and cancels', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var canceled = false;
      await tester.pumpWidget(
        wrapApp(
          SizedBox(
            width: 320,
            child: GlassSearchBar(
              controller: controller,
              showsCancelButton: true,
              onCancel: () => canceled = true,
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(CupertinoTextField), 'manga');
      await tester.pumpAndSettle();
      expect(find.byIcon(CupertinoIcons.clear_circled_solid), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(controller.text, isEmpty);
      expect(canceled, isTrue);
    });

    testWidgets('GlassSearchBar supports cancelAsIcon and Escape shortcut', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var canceled = 0;
      await tester.pumpWidget(
        wrapApp(
          SizedBox(
            width: 320,
            child: GlassSearchBar(
              controller: controller,
              showsCancelButton: true,
              cancelAsIcon: true,
              onCancel: () => canceled++,
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(CupertinoTextField), 'vault');
      await tester.pumpAndSettle();
      expect(find.text('Cancel'), findsNothing);
      expect(find.bySemanticsLabel('Close search'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(controller.text, isEmpty);
      expect(canceled, 1);

      await tester.enterText(find.byType(CupertinoTextField), 'again');
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Close search'));
      await tester.pumpAndSettle();
      expect(controller.text, isEmpty);
      expect(canceled, 2);
    });

    testWidgets(
      'GlassSearchBar cleanly swaps controller and focusNode without leaking listeners',
      (tester) async {
        final ctrlA = TextEditingController();
        final ctrlB = TextEditingController();
        final focusA = FocusNode();
        final focusB = FocusNode();
        addTearDown(() {
          ctrlA.dispose();
          ctrlB.dispose();
          focusA.dispose();
          focusB.dispose();
        });

        await tester.pumpWidget(
          wrapApp(
            SizedBox(
              width: 320,
              child: GlassSearchBar(controller: ctrlA, focusNode: focusA),
            ),
          ),
        );
        await tester.pumpWidget(
          wrapApp(
            SizedBox(
              width: 320,
              child: GlassSearchBar(controller: ctrlB, focusNode: focusB),
            ),
          ),
        );

        // Mutating the detached controller/focusNode must not trigger errors or
        // resurrect the clear glyph for ctrlB.
        ctrlA.text = 'old';
        focusA.requestFocus();
        await tester.pump();
        expect(find.byIcon(CupertinoIcons.clear_circled_solid), findsNothing);

        ctrlB.text = 'new';
        focusB.requestFocus();
        await tester.pump();
        expect(find.byIcon(CupertinoIcons.clear_circled_solid), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'GlassPasswordField toggles obscureText and GlassPicker renders',
      (tester) async {
        var pickerTapped = false;
        await tester.pumpWidget(
          wrapApp(
            SizedBox(
              width: 280,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const GlassPasswordField(placeholder: 'Passphrase'),
                  const SizedBox(height: 12),
                  GlassPicker(
                    value: 'iCloud',
                    onTap: () => pickerTapped = true,
                  ),
                ],
              ),
            ),
          ),
        );

        CupertinoTextField field() =>
            tester.widget<CupertinoTextField>(find.byType(CupertinoTextField));
        expect(field().obscureText, isTrue);

        await tester.tap(find.byIcon(CupertinoIcons.eye));
        await tester.pumpAndSettle();
        expect(field().obscureText, isFalse);

        await tester.tap(find.text('iCloud'));
        await tester.pumpAndSettle();
        expect(pickerTapped, isTrue);
      },
    );

    testWidgets(
      'GlassTextField ignores Material filled InputDecorationTheme and preserves 38x38 suffixIcon',
      (tester) async {
        const suffixKey = Key('biometric-suffix');
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(size: Size(800, 900)),
            child: MaterialApp(
              theme: ThemeData(
                brightness: Brightness.dark,
                inputDecorationTheme: const InputDecorationTheme(
                  filled: true,
                  fillColor: Colors.red,
                ),
              ),
              home: const GlassTheme(
                data: GlassThemeData(profile: GlassOpticalProfile.clear),
                child: Scaffold(
                  body: Center(
                    child: InheritedGlassSurfaceStyle(
                      surfaceStyle: GlassSurfaceStyle.solid,
                      child: SizedBox(
                        width: 300,
                        child: GlassTextField(
                          height: 52,
                          padding: EdgeInsets.fromLTRB(18, 12, 7, 12),
                          placeholder: 'Name',
                          suffixIcon: SizedBox(
                            key: suffixKey,
                            width: 38,
                            height: 38,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        final field = tester.widget<CupertinoTextField>(
          find.byType(CupertinoTextField),
        );
        expect(field.decoration, isNull);
        expect(tester.getSize(find.byKey(suffixKey)), const Size(38, 38));
      },
    );

    testWidgets(
      'GlassPasswordField toggles visibility and keeps extraTrailing 38x38',
      (tester) async {
        const bioKey = Key('bio-btn');
        var bioTapped = false;
        await tester.pumpWidget(
          wrapApp(
            InheritedGlassSurfaceStyle(
              surfaceStyle: GlassSurfaceStyle.solid,
              child: SizedBox(
                width: 320,
                child: GlassPasswordField(
                  height: 52,
                  placeholder: 'Master Password',
                  extraTrailing: GestureDetector(
                    key: bioKey,
                    onTap: () => bioTapped = true,
                    child: const SizedBox(
                      width: 38,
                      height: 38,
                      child: Icon(CupertinoIcons.person_crop_circle),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        CupertinoTextField field() =>
            tester.widget<CupertinoTextField>(find.byType(CupertinoTextField));
        expect(field().obscureText, isTrue);
        expect(tester.getSize(find.byKey(bioKey)), const Size(38, 38));

        await tester.tap(find.byIcon(CupertinoIcons.eye));
        await tester.pumpAndSettle();
        expect(field().obscureText, isFalse);

        await tester.tap(find.byKey(bioKey));
        await tester.pumpAndSettle();
        expect(bioTapped, isTrue);
        expect(field().obscureText, isFalse);
      },
    );

    testWidgets('GlassGroupedSection forces solid well for GlassListTile', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        wrapApp(
          SizedBox(
            width: 340,
            child: GlassGroupedSection(
              header: const Text('SECURITY'),
              footer: const Text('Zero plaintext.'),
              children: [
                GlassListTile(
                  title: const Text('Auto-Lock'),
                  subtitle: const Text('On background'),
                  onTap: () => tapped = true,
                ),
                const GlassListTile(
                  title: Text('Encryption'),
                  trailing: Text('ML-KEM-1024'),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('SECURITY'), findsOneWidget);
      expect(find.text('Zero plaintext.'), findsOneWidget);
      expect(find.byType(GlassContainer), findsNothing);

      await tester.tap(find.text('Auto-Lock'));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });

    testWidgets(
      'GlassGroupedSection indents separator from start (right) edge in RTL',
      (tester) async {
        await tester.pumpWidget(
          wrapApp(
            Directionality(
              textDirection: TextDirection.rtl,
              child: const SizedBox(
                width: 340,
                child: GlassGroupedSection(
                  children: [
                    GlassListTile(title: Text('Row A')),
                    GlassListTile(title: Text('Row B')),
                  ],
                ),
              ),
            ),
          ),
        );

        final cardRect = tester.getRect(find.byType(ClipRSuperellipse));
        final sepPadding = tester.widget<Padding>(
          find.byWidgetPredicate(
            (w) =>
                w is Padding &&
                w.padding == const EdgeInsetsDirectional.only(start: 16),
          ),
        );
        final sepRect = tester.getRect(
          find.descendant(
            of: find.byWidget(sepPadding),
            matching: find.byType(Container),
          ),
        );
        expect(sepRect.left, closeTo(cardRect.left, 0.5));
        expect(cardRect.right - sepRect.right, closeTo(16.0, 0.5));
      },
    );

    testWidgets(
      'GlassSearchBar places search icon to the right of input in RTL',
      (tester) async {
        await tester.pumpWidget(
          wrapApp(
            const Directionality(
              textDirection: TextDirection.rtl,
              child: SizedBox(
                width: 340,
                child: GlassSearchBar(placeholder: 'Search'),
              ),
            ),
          ),
        );

        final iconCenter = tester.getCenter(find.byIcon(CupertinoIcons.search));
        final inputCenter = tester.getCenter(find.byType(CupertinoTextField));
        expect(iconCenter.dx, greaterThan(inputCenter.dx));
      },
    );

    testWidgets(
      'GlassSearchBar forwards grouped: true to container and cancel controls',
      (tester) async {
        await tester.pumpWidget(
          wrapApp(
            const GlassLayer(
              child: LiquidGlassBlendGroup(
                child: SizedBox(
                  width: 340,
                  child: GlassSearchBar(
                    grouped: true,
                    cancelButtonAlwaysVisible: true,
                    cancelAsIcon: true,
                  ),
                ),
              ),
            ),
          ),
        );
        expect(
          tester
              .widgetList<GlassContainer>(find.byType(GlassContainer))
              .every((c) => c.grouped),
          isTrue,
        );
        expect(
          tester.widget<GlassIconButton>(find.byType(GlassIconButton)).grouped,
          isTrue,
        );

        await tester.pumpWidget(
          wrapApp(
            const GlassLayer(
              child: LiquidGlassBlendGroup(
                child: SizedBox(
                  width: 340,
                  child: GlassSearchBar(
                    grouped: true,
                    cancelButtonAlwaysVisible: true,
                    cancelAsIcon: false,
                  ),
                ),
              ),
            ),
          ),
        );
        expect(
          tester.widget<GlassButton>(find.byType(GlassButton)).grouped,
          isTrue,
        );
      },
    );

    testWidgets(
      'GlassSearchBar and GlassTextField use canonical accent for cursorColor',
      (tester) async {
        for (final brightness in [Brightness.dark, Brightness.light]) {
          await tester.pumpWidget(
            wrapCupertinoApp(
              const Column(
                children: [
                  GlassSearchBar(placeholder: 'Search'),
                  GlassTextField(placeholder: 'Name'),
                ],
              ),
              rootBrightness: brightness,
              theme: GlassThemeData(brightness: brightness),
            ),
          );
          final expected = brightness == Brightness.dark
              ? GlassColors.dark.accent
              : GlassColors.light.accent;
          final fields = tester
              .widgetList<CupertinoTextField>(find.byType(CupertinoTextField))
              .toList();
          expect(fields, hasLength(2));
          for (final field in fields) {
            expect(field.cursorColor, expected);
          }
        }
      },
    );
  });
}
