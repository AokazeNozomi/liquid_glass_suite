import 'dart:ui' show Tristate;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

enum _NavDest { inbox, starred, archive, settings, trash }

List<GlassSidebarSection<_NavDest>> _sampleSections({
  bool collapsible = true,
  bool initiallyExpanded = true,
}) {
  return [
    GlassSidebarSection<_NavDest>(
      title: 'Mailboxes',
      collapsible: collapsible,
      initiallyExpanded: initiallyExpanded,
      items: const [
        GlassSidebarItem<_NavDest>(
          value: _NavDest.inbox,
          icon: Icon(CupertinoIcons.tray),
          activeIcon: Icon(CupertinoIcons.tray_fill),
          label: 'Inbox',
          badgeCount: 142,
        ),
        GlassSidebarItem<_NavDest>(
          value: _NavDest.starred,
          icon: Icon(CupertinoIcons.star),
          activeIcon: Icon(CupertinoIcons.star_fill),
          label: 'Starred',
          badgeCount: 4,
        ),
        GlassSidebarItem<_NavDest>(
          value: _NavDest.archive,
          icon: Icon(CupertinoIcons.archivebox),
          label: 'Archive',
          enabled: false,
        ),
      ],
    ),
    const GlassSidebarSection<_NavDest>(
      title: 'System',
      items: [
        GlassSidebarItem<_NavDest>(
          value: _NavDest.settings,
          icon: Icon(CupertinoIcons.gear),
          activeIcon: Icon(CupertinoIcons.gear_solid),
          label: 'Settings',
          badgeCount: 0,
        ),
        GlassSidebarItem<_NavDest>(
          value: _NavDest.trash,
          icon: Icon(CupertinoIcons.trash),
          label: 'Trash',
          semanticLabel: 'Deleted items',
        ),
      ],
    ),
  ];
}

void main() {
  group('GlassSidebar', () {
    testWidgets(
      'selects enabled items with selection feedback and ignores disabled items',
      (tester) async {
        _NavDest? selected = _NavDest.inbox;
        final feedback = RecordingGlassFeedback();
        final calls = <_NavDest>[];

        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) => SizedBox(
                height: 500,
                child: GlassSidebar<_NavDest>(
                  sections: _sampleSections(),
                  selectedValue: selected,
                  semanticLabel: 'Primary navigation',
                  onSelected: (value) {
                    calls.add(value);
                    setState(() => selected = value);
                  },
                ),
              ),
            ),
            theme: GlassThemeData(feedback: feedback),
          ),
        );

        // Selecting a new item triggers onSelected and emits feedback.
        await tester.tap(find.text('Starred'));
        await tester.pumpAndSettle();
        expect(selected, _NavDest.starred);
        expect(calls, [_NavDest.starred]);
        expect(feedback.events, [GlassFeedbackKind.selection]);

        // Selecting the already-selected item suppresses feedback.
        feedback.clear();
        await tester.tap(find.text('Starred'));
        await tester.pumpAndSettle();
        expect(feedback.events, isEmpty);

        // Disabled item ignores tap and emits zero feedback.
        calls.clear();
        feedback.clear();
        await tester.tap(find.text('Archive'));
        await tester.pumpAndSettle();
        expect(selected, _NavDest.starred);
        expect(calls, isEmpty);
        expect(feedback.events, isEmpty);
      },
    );

    testWidgets('suppresses feedback when enableHaptics is false', (
      tester,
    ) async {
      _NavDest? selected = _NavDest.inbox;
      final feedback = RecordingGlassFeedback();

      await tester.pumpWidget(
        wrapCupertinoApp(
          StatefulBuilder(
            builder: (context, setState) => GlassSidebar<_NavDest>(
              sections: _sampleSections(),
              selectedValue: selected,
              enableHaptics: false,
              onSelected: (value) => setState(() => selected = value),
            ),
          ),
          theme: GlassThemeData(feedback: feedback),
        ),
      );

      await tester.tap(find.text('Starred'));
      await tester.pumpAndSettle();
      expect(selected, _NavDest.starred);
      expect(feedback.events, isEmpty);
    });

    testWidgets('caps badge count at 99+ and uses tabular figures', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapCupertinoApp(
          GlassSidebar<_NavDest>(
            sections: _sampleSections(),
            selectedValue: _NavDest.inbox,
            onSelected: (_) {},
          ),
        ),
      );

      expect(find.text('99+'), findsOneWidget);
      expect(find.text('142'), findsNothing);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('0'), findsNothing);

      final badgeText = tester.widget<Text>(find.text('99+'));
      expect(
        badgeText.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    });

    testWidgets(
      'collapsible section toggles visibility and mirrors chevron in RTL',
      (tester) async {
        // LTR first.
        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              sections: _sampleSections(collapsible: true),
              selectedValue: _NavDest.inbox,
              onSelected: (_) {},
            ),
          ),
        );

        expect(find.byIcon(CupertinoIcons.chevron_down), findsOneWidget);
        expect(find.text('Inbox'), findsOneWidget);

        await tester.tap(find.text('Mailboxes'));
        await tester.pumpAndSettle();

        expect(find.byIcon(CupertinoIcons.chevron_right), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.chevron_left), findsNothing);
        expect(find.text('Inbox'), findsNothing);

        await tester.tap(find.text('Mailboxes'));
        await tester.pumpAndSettle();
        expect(find.byIcon(CupertinoIcons.chevron_down), findsOneWidget);
        expect(find.text('Inbox'), findsOneWidget);

        // Now verify RTL mirrors collapsed chevron to chevron_left.
        await tester.pumpWidget(
          wrapCupertinoApp(
            Directionality(
              textDirection: TextDirection.rtl,
              child: GlassSidebar<_NavDest>(
                sections: _sampleSections(
                  collapsible: true,
                  initiallyExpanded: false,
                ),
                selectedValue: _NavDest.inbox,
                onSelected: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(CupertinoIcons.chevron_left), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.chevron_right), findsNothing);
      },
    );

    testWidgets('activates items via keyboard Enter and Space', (tester) async {
      _NavDest? selected = _NavDest.inbox;
      final feedback = RecordingGlassFeedback();

      await tester.pumpWidget(
        wrapCupertinoApp(
          StatefulBuilder(
            builder: (context, setState) => GlassSidebar<_NavDest>(
              sections: const [
                GlassSidebarSection<_NavDest>(
                  items: [
                    GlassSidebarItem<_NavDest>(
                      value: _NavDest.inbox,
                      icon: Icon(CupertinoIcons.tray),
                      label: 'Inbox',
                    ),
                    GlassSidebarItem<_NavDest>(
                      value: _NavDest.starred,
                      icon: Icon(CupertinoIcons.star),
                      label: 'Starred',
                    ),
                    GlassSidebarItem<_NavDest>(
                      value: _NavDest.archive,
                      icon: Icon(CupertinoIcons.archivebox),
                      label: 'Archive',
                      enabled: false,
                    ),
                    GlassSidebarItem<_NavDest>(
                      value: _NavDest.settings,
                      icon: Icon(CupertinoIcons.gear),
                      label: 'Settings',
                    ),
                  ],
                ),
              ],
              selectedValue: selected,
              onSelected: (value) => setState(() => selected = value),
            ),
          ),
          theme: GlassThemeData(feedback: feedback),
        ),
      );

      // Focus first item (Inbox), Tab to Starred, activate with Enter.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(selected, _NavDest.starred);
      expect(feedback.events, [GlassFeedbackKind.selection]);

      // Tab skips disabled Archive and lands on Settings; activate with Space.
      feedback.clear();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(selected, _NavDest.settings);
      expect(feedback.events, [GlassFeedbackKind.selection]);
    });

    testWidgets(
      'propagates GlassSurfaceStyle.solid to header, item trailing, and footer',
      (tester) async {
        GlassSurfaceStyle? headerStyle;
        GlassSurfaceStyle? itemStyle;
        GlassSurfaceStyle? footerStyle;

        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              header: Builder(
                builder: (context) {
                  headerStyle = InheritedGlassSurfaceStyle.of(context);
                  return const Text('Header');
                },
              ),
              footer: Builder(
                builder: (context) {
                  footerStyle = InheritedGlassSurfaceStyle.of(context);
                  return const Text('Footer');
                },
              ),
              sections: [
                GlassSidebarSection<_NavDest>(
                  items: [
                    GlassSidebarItem<_NavDest>(
                      value: _NavDest.inbox,
                      icon: const Icon(CupertinoIcons.tray),
                      label: 'Inbox',
                      trailing: Builder(
                        builder: (context) {
                          itemStyle = InheritedGlassSurfaceStyle.of(context);
                          return const Icon(CupertinoIcons.chevron_forward);
                        },
                      ),
                    ),
                  ],
                ),
              ],
              selectedValue: _NavDest.inbox,
              onSelected: (_) {},
            ),
          ),
        );

        expect(headerStyle, GlassSurfaceStyle.solid);
        expect(itemStyle, GlassSurfaceStyle.solid);
        expect(footerStyle, GlassSurfaceStyle.solid);
      },
    );

    testWidgets(
      'mounts zero LiquidGlass, LiquidGlassLayer, or BackdropFilter under reduceTransparency',
      (tester) async {
        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              sections: _sampleSections(),
              selectedValue: _NavDest.inbox,
              onSelected: (_) {},
            ),
            theme: const GlassThemeData(reduceTransparency: true),
          ),
        );

        expect(find.byType(LiquidGlass), findsNothing);
        expect(find.byType(LiquidGlassLayer), findsNothing);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.byType(AnimatedOpacity), findsNothing);
      },
    );

    testWidgets(
      'collapses sections immediately under reduceMotion and exposes semantics',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              sections: _sampleSections(collapsible: true),
              selectedValue: _NavDest.inbox,
              semanticLabel: 'Sidebar nav',
              onSelected: (_) {},
            ),
            theme: const GlassThemeData(reduceMotion: true),
          ),
        );

        // Toggle section and pump a single frame — reduceMotion collapses immediately.
        await tester.tap(find.text('Mailboxes'));
        await tester.pump();
        expect(find.text('Inbox'), findsNothing);

        // Verify custom semantic label on Trash item.
        final trashSemantics = tester.getSemantics(
          find.bySemanticsLabel('Deleted items'),
        );
        expect(trashSemantics.label, 'Deleted items');
        handle.dispose();
      },
    );

    testWidgets(
      'renders cleanly in light, dark, highContrast, and unbounded height',
      (tester) async {
        for (final brightness in [Brightness.light, Brightness.dark]) {
          await tester.pumpWidget(
            wrapCupertinoApp(
              SingleChildScrollView(
                child: GlassSidebar<_NavDest>(
                  sections: _sampleSections(),
                  selectedValue: _NavDest.inbox,
                  onSelected: (_) {},
                  header: const Text('Workspace'),
                  footer: const Text('v1.0'),
                ),
              ),
              rootBrightness: brightness,
              theme: GlassThemeData(brightness: brightness, highContrast: true),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Workspace'), findsOneWidget);
          expect(find.text('v1.0'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'syncs expanded state safely when sections list grows/shrinks',
      (tester) async {
        var expandedCount = 2;
        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) => Column(
                children: [
                  CupertinoButton(
                    onPressed: () => setState(() {
                      expandedCount = expandedCount == 2 ? 1 : 2;
                    }),
                    child: const Text('ToggleCount'),
                  ),
                  Expanded(
                    child: GlassSidebar<_NavDest>(
                      sections: _sampleSections().take(expandedCount).toList(),
                      selectedValue: _NavDest.inbox,
                      onSelected: (_) {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('Settings'), findsOneWidget);
        await tester.tap(find.text('ToggleCount'));
        await tester.pumpAndSettle();
        expect(find.text('Settings'), findsNothing);
        await tester.tap(find.text('ToggleCount'));
        await tester.pumpAndSettle();
        expect(find.text('Settings'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'preserves focusable, item, header expanded, and trailing semantics and toggles collapsible header via Enter/Space',
      (tester) async {
        final handle = tester.ensureSemantics();
        var infoTapped = false;
        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              semanticLabel: 'Sidebar root',
              sections: [
                GlassSidebarSection<_NavDest>(
                  title: 'Mail',
                  collapsible: true,
                  items: [
                    GlassSidebarItem<_NavDest>(
                      value: _NavDest.inbox,
                      icon: const Icon(CupertinoIcons.tray),
                      label: 'Inbox',
                      trailing: CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => infoTapped = true,
                        child: Semantics(
                          button: true,
                          label: 'Inbox info',
                          child: const Icon(CupertinoIcons.info),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              selectedValue: _NavDest.inbox,
              onSelected: (_) {},
            ),
          ),
        );

        final headerNode = tester.getSemantics(find.bySemanticsLabel('Mail'));
        expect(headerNode.flagsCollection.isHeader, isTrue);
        expect(headerNode.flagsCollection.isButton, isTrue);
        expect(headerNode.flagsCollection.isExpanded, Tristate.isTrue);

        final inboxNode = tester.getSemantics(find.bySemanticsLabel('Inbox'));
        expect(inboxNode.flagsCollection.isSelected, Tristate.isTrue);
        expect(inboxNode.flagsCollection.isButton, isTrue);
        expect(inboxNode.flagsCollection.isFocused, isNot(Tristate.none));
        expect(find.bySemanticsLabel('Inbox info'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Inbox info'));
        await tester.pump();
        expect(infoTapped, isTrue);

        // Toggle collapsible section header via keyboard Enter and Space.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.text('Inbox'), findsNothing);

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(find.text('Inbox'), findsOneWidget);
        handle.dispose();
      },
    );

    testWidgets(
      'renders native white-on-accent selected row with zero drop shadows',
      (tester) async {
        IconThemeData iconThemeFor(IconData icon) => tester
            .widget<IconTheme>(
              find
                  .ancestor(
                    of: find.byIcon(icon),
                    matching: find.byType(IconTheme),
                  )
                  .first,
            )
            .data;

        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              sections: [
                GlassSidebarSection<_NavDest>(
                  title: 'Mail',
                  items: const [
                    GlassSidebarItem<_NavDest>(
                      value: _NavDest.inbox,
                      icon: Icon(CupertinoIcons.tray),
                      activeIcon: Icon(CupertinoIcons.tray_fill),
                      trailing: Icon(CupertinoIcons.pin_fill),
                      label: 'Inbox',
                    ),
                    GlassSidebarItem<_NavDest>(
                      value: _NavDest.starred,
                      icon: Icon(CupertinoIcons.star),
                      label: 'Starred',
                    ),
                  ],
                ),
              ],
              selectedValue: _NavDest.inbox,
              onSelected: (_) {},
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(brightness: Brightness.dark),
          ),
        );
        final darkTheme = iconThemeFor(CupertinoIcons.tray_fill);
        final darkLabel = tester.widget<Text>(find.text('Inbox')).style!;
        final darkTrailingTheme = iconThemeFor(CupertinoIcons.pin_fill);
        expect(darkTheme.color, CupertinoColors.white);
        expect(darkTheme.shadows, isNull);
        expect(darkLabel.color, CupertinoColors.white);
        expect(darkTrailingTheme.color, CupertinoColors.white);
        expect(darkTrailingTheme.shadows, isNull);
        // Only the selected enabled row pill uses GlassVibrantTint.fill;
        // unselected enabled leading icons match Apple's non-vibrant accent.
        expect(find.byType(GlassVibrantTint), findsOneWidget);
        expect(
          find.ancestor(
            of: find.byIcon(CupertinoIcons.star),
            matching: find.byType(GlassVibrantTint),
          ),
          findsNothing,
        );
        final darkUnselectedTheme = iconThemeFor(CupertinoIcons.star);
        expect(darkUnselectedTheme.color, GlassColors.dark.accent);
        expect(darkUnselectedTheme.shadows, isNull);

        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              sections: const [
                GlassSidebarSection<_NavDest>(
                  items: [
                    GlassSidebarItem<_NavDest>(
                      value: _NavDest.archive,
                      icon: Icon(CupertinoIcons.archivebox),
                      trailing: Icon(CupertinoIcons.pin_fill),
                      label: 'Archive',
                      enabled: false,
                    ),
                  ],
                ),
              ],
              selectedValue: _NavDest.archive,
              onSelected: (_) {},
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(brightness: Brightness.dark),
          ),
        );
        final disabledSelectedTheme = iconThemeFor(CupertinoIcons.archivebox);
        final disabledLabel = tester.widget<Text>(find.text('Archive')).style!;
        final disabledTrailingTheme = iconThemeFor(CupertinoIcons.pin_fill);
        expect(
          disabledSelectedTheme.color,
          GlassColors.dark.labelTertiary.withValues(alpha: 0.42),
        );
        expect(disabledSelectedTheme.shadows, isNull);
        expect(
          disabledLabel.color,
          GlassColors.dark.labelTertiary.withValues(alpha: 0.42),
        );
        expect(
          disabledTrailingTheme.color,
          GlassColors.dark.labelTertiary.withValues(alpha: 0.42),
        );
        expect(disabledTrailingTheme.shadows, isNull);
        expect(find.byType(GlassVibrantTint), findsNothing);

        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              sections: _sampleSections(),
              selectedValue: _NavDest.inbox,
              onSelected: (_) {},
            ),
            rootBrightness: Brightness.light,
            theme: const GlassThemeData(brightness: Brightness.light),
          ),
        );
        final lightTheme = iconThemeFor(CupertinoIcons.tray_fill);
        final lightLabel = tester.widget<Text>(find.text('Inbox')).style!;
        expect(lightTheme.color, CupertinoColors.white);
        expect(lightTheme.shadows, isNull);
        expect(lightLabel.color, CupertinoColors.white);
        expect(
          find.ancestor(
            of: find.byIcon(CupertinoIcons.star),
            matching: find.byType(GlassVibrantTint),
          ),
          findsNothing,
        );
        final lightUnselectedTheme = iconThemeFor(CupertinoIcons.star);
        expect(lightUnselectedTheme.color, GlassColors.light.accent);
        expect(lightUnselectedTheme.shadows, isNull);

        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              sections: _sampleSections(),
              selectedValue: _NavDest.inbox,
              onSelected: (_) {},
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(
              brightness: Brightness.dark,
              reduceTransparency: true,
            ),
          ),
        );
        final opaqueDarkTheme = iconThemeFor(CupertinoIcons.tray_fill);
        expect(opaqueDarkTheme.color, CupertinoColors.white);
        expect(opaqueDarkTheme.shadows, isNull);
        expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);
        final opaquePillBox = find.byWidgetPredicate(
          (w) =>
              (w is DecoratedBox &&
                  w.decoration is BoxDecoration &&
                  (w.decoration as BoxDecoration).color ==
                      GlassColors.dark.accent) ||
              (w is ColoredBox && w.color == GlassColors.dark.accent),
        );
        expect(opaquePillBox, findsOneWidget);

        // Translucent custom accentColor must also fall back to a colored pill
        // instead of white-on-white.
        const translucentAccent = Color(0xB30091FF);
        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              sections: _sampleSections(),
              selectedValue: _NavDest.inbox,
              onSelected: (_) {},
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(
              brightness: Brightness.dark,
              accentColor: translucentAccent,
            ),
          ),
        );
        final translucentPillBox = find.byWidgetPredicate(
          (w) =>
              (w is DecoratedBox &&
                  w.decoration is BoxDecoration &&
                  (w.decoration as BoxDecoration).color == translucentAccent) ||
              (w is ColoredBox && w.color == translucentAccent),
        );
        expect(translucentPillBox, findsOneWidget);
        expect(
          tester.layers.whereType<BackdropFilterLayer>().where(
            (layer) =>
                layer.runtimeType == BackdropFilterLayer &&
                layer.backdropKey == null &&
                layer.filter is ColorFilter,
          ),
          isEmpty,
        );
      },
    );

    testWidgets(
      'applies Apple 3% accent wash only on dark live glass and emits zero backdrops in solid mode',
      (tester) async {
        GlassContainer outerContainer() =>
            tester.widget<GlassContainer>(find.byType(GlassContainer).first);

        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              sections: _sampleSections(),
              selectedValue: _NavDest.inbox,
              onSelected: (_) {},
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(brightness: Brightness.dark),
          ),
        );
        expect(
          outerContainer().tintColor,
          GlassColors.dark.accent.withValues(alpha: 0.03),
        );

        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              sections: _sampleSections(),
              selectedValue: _NavDest.inbox,
              onSelected: (_) {},
            ),
            rootBrightness: Brightness.light,
            theme: const GlassThemeData(brightness: Brightness.light),
          ),
        );
        expect(outerContainer().tintColor, isNull);

        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              sections: _sampleSections(),
              selectedValue: _NavDest.inbox,
              onSelected: (_) {},
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(
              brightness: Brightness.dark,
              reduceTransparency: true,
            ),
          ),
        );
        expect(outerContainer().tintColor, isNull);

        await tester.pumpWidget(
          wrapCupertinoApp(
            GlassSidebar<_NavDest>(
              sections: _sampleSections(),
              selectedValue: _NavDest.inbox,
              surfaceStyle: GlassSurfaceStyle.solid,
              onSelected: (_) {},
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(brightness: Brightness.dark),
          ),
        );
        expect(outerContainer().tintColor, isNull);
        expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);
      },
    );
  });
}
