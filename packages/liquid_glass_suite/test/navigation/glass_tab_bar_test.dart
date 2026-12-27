import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

const _items = [
  GlassTabItem(
    icon: Icon(CupertinoIcons.house),
    activeIcon: Icon(CupertinoIcons.house_fill),
    label: 'Home',
  ),
  GlassTabItem(
    icon: Icon(CupertinoIcons.book),
    activeIcon: Icon(CupertinoIcons.book_fill),
    label: 'Library',
    badgeCount: 5,
  ),
  GlassTabItem(
    icon: Icon(CupertinoIcons.gear),
    activeIcon: Icon(CupertinoIcons.gear_solid),
    label: 'Settings',
  ),
];

void main() {
  group('GlassTabBar', () {
    testWidgets(
      'selects tabs by tap and drag with selection feedback inside one BackdropGroup',
      (tester) async {
        var selected = 0;
        final feedback = RecordingGlassFeedback();
        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 390,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: selected,
                  onSelected: (index) => setState(() => selected = index),
                  trailingAction: GlassIconButton(
                    icon: const Icon(CupertinoIcons.search),
                    size: 56,
                    semanticLabel: 'Search',
                    onPressed: () {},
                  ),
                ),
              ),
            ),
            theme: GlassThemeData(feedback: feedback),
          ),
        );

        expect(find.byType(BackdropGroup), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        final layers = tester.widgetList<LiquidGlassLayer>(
          find.byType(LiquidGlassLayer),
        );
        expect(layers, isNotEmpty);
        for (final layer in layers) {
          expect(layer.useBackdropGroup, isTrue);
        }

        await tester.tap(find.text('Library'));
        await tester.pumpAndSettle();
        expect(selected, 1);
        expect(feedback.events, [GlassFeedbackKind.selection]);

        feedback.clear();
        await tester.drag(
          find.byType(GlassContainer).first,
          const Offset(140, 0),
        );
        await tester.pumpAndSettle();
        expect(selected, 2);
        expect(feedback.events, [GlassFeedbackKind.selection]);
      },
    );

    testWidgets('mirrors tap hit-testing, drag delta, and thumb in RTL', (
      tester,
    ) async {
      var selected = 0;
      await tester.pumpWidget(
        wrapCupertinoApp(
          Directionality(
            textDirection: TextDirection.rtl,
            child: StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 360,
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: selected,
                  onSelected: (index) => setState(() => selected = index),
                ),
              ),
            ),
          ),
        ),
      );

      final barRect = tester.getRect(find.byType(GlassTabBar));
      final thumbAtZero = tester.getRect(find.byType(GlassLensThumb));
      expect(thumbAtZero.center.dx, greaterThan(barRect.center.dx));

      await tester.tapAt(Offset(barRect.left + 30, barRect.center.dy));
      await tester.pumpAndSettle();
      expect(selected, 2);

      await tester.tapAt(Offset(barRect.right - 30, barRect.center.dy));
      await tester.pumpAndSettle();
      expect(selected, 0);

      await tester.drag(find.byType(GlassTabBar), const Offset(-140, 0));
      await tester.pumpAndSettle();
      expect(selected, greaterThan(0));
    });

    testWidgets(
      'honors reduceMotion, reduceTransparency, and highContrast in pure CupertinoApp',
      (tester) async {
        var selected = 0;
        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassTheme(
              data: const GlassThemeData(
                reduceMotion: true,
                reduceTransparency: true,
                highContrast: true,
              ),
              child: StatefulBuilder(
                builder: (context, setState) => SizedBox(
                  width: 360,
                  child: GlassTabBar(
                    items: const [
                      GlassTabItem(
                        icon: Icon(CupertinoIcons.house),
                        label: 'Home',
                      ),
                      GlassTabItem(
                        icon: Icon(CupertinoIcons.bell),
                        label: 'Alerts',
                        badgeCount: 120,
                      ),
                    ],
                    selectedIndex: selected,
                    onSelected: (index) => setState(() => selected = index),
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('99+'), findsOneWidget);
        expect(find.byType(LiquidGlass), findsNothing);
        expect(find.bySemanticsLabel('Alerts, 99+ unread'), findsOneWidget);

        await tester.tap(find.text('Alerts'));
        await tester.pump();
        expect(selected, 1);
      },
    );
  });
}
