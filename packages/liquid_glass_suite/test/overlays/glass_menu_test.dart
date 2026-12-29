import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

import '../test_harness.dart';

void main() {
  group('GlassMenu', () {
    testWidgets('opens, runs item callback and auto-closes', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        wrapApp(
          GlassMenu(
            triggerBuilder: (_, toggle) =>
                GlassButton(label: 'Open Menu', onTap: toggle),
            items: [
              GlassMenuItem(title: 'New Folder', onTap: () => tapped = true),
              const GlassMenuDivider(),
              const GlassMenuItem(title: 'Delete', isDestructive: true),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Open Menu'));
      await tester.pumpAndSettle();
      expect(find.text('New Folder'), findsOneWidget);

      await tester.tap(find.text('New Folder'));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
      expect(find.text('New Folder'), findsNothing);
    });

    testWidgets('dismisses on outside barrier tap', (tester) async {
      final controller = GlassMenuController();
      await tester.pumpWidget(
        wrapApp(
          GlassMenu(
            controller: controller,
            trigger: const SizedBox(width: 80, height: 40, child: Text('Menu')),
            items: [GlassMenuItem(title: 'Option', onTap: () {})],
          ),
        ),
      );

      controller.open();
      await tester.pumpAndSettle();
      expect(find.text('Option'), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Option'), findsNothing);
    });

    testWidgets(
      'inPlaceMorph anchors over trigger corner with section header and leading checkmark',
      (tester) async {
        await tester.pumpWidget(
          wrapApp(
            Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 40, top: 80),
                child: GlassMenu(
                  inPlaceMorph: true,
                  menuAlignment: GlassMenuAlignment.bottomLeft,
                  menuWidth: 220,
                  menuSemanticLabel: 'In-Place Sort Menu',
                  triggerBuilder: (_, toggle) =>
                      GlassButton(label: 'Sort', height: 44, onTap: toggle),
                  items: [
                    const GlassMenuSectionHeader(title: 'Sort By'),
                    GlassMenuItem(
                      title: 'Date Added',
                      isSelected: true,
                      onTap: () {},
                    ),
                    GlassMenuItem(title: 'Title', onTap: () {}),
                  ],
                ),
              ),
            ),
          ),
        );

        final triggerRect = tester.getRect(find.byType(GlassButton));
        await tester.tap(find.text('Sort'));
        await tester.pumpAndSettle();

        final menuRect = tester.getRect(
          find.bySemanticsLabel('In-Place Sort Menu'),
        );
        expect(menuRect.left, closeTo(triggerRect.left, 0.5));
        expect(menuRect.top, closeTo(triggerRect.top - 4.0, 0.5));

        expect(find.text('Sort By'), findsOneWidget);
        final checkRect = tester.getRect(
          find.byIcon(CupertinoIcons.checkmark_alt),
        );
        final selectedTitleRect = tester.getRect(find.text('Date Added'));
        expect(checkRect.center.dx, lessThan(selectedTitleRect.left));

        final selectedContainer = tester.widget<AnimatedContainer>(
          find
              .ancestor(
                of: find.text('Date Added'),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        final shapeDec = selectedContainer.decoration! as ShapeDecoration;
        expect(shapeDec.color, const Color(0x00000000));
      },
    );

    testWidgets(
      'press-and-hold opens menu, dragging highlights item 2, release activates and closes with feedback',
      (tester) async {
        final activated = <int>[];
        final feedback = RecordingGlassFeedback();
        await tester.pumpWidget(
          wrapApp(
            Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 40, top: 80),
                child: GlassMenu(
                  menuWidth: 220,
                  menuAlignment: GlassMenuAlignment.bottomLeft,
                  triggerBuilder: (_, toggle) =>
                      GlassButton(label: 'Actions', height: 44, onTap: toggle),
                  items: [
                    GlassMenuItem(
                      title: 'First Item',
                      onTap: () => activated.add(1),
                    ),
                    GlassMenuItem(
                      title: 'Second Item',
                      onTap: () => activated.add(2),
                    ),
                  ],
                ),
              ),
            ),
            feedback: feedback,
          ),
        );

        final triggerCenter = tester.getCenter(find.text('Actions'));
        final gesture = await tester.startGesture(triggerCenter);
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();

        expect(find.text('First Item'), findsOneWidget);
        expect(find.text('Second Item'), findsOneWidget);
        expect(feedback.events, contains(GlassFeedbackKind.impactLight));

        final item2Center = tester.getCenter(find.text('Second Item'));
        await gesture.moveTo(item2Center);
        await tester.pumpAndSettle();
        expect(feedback.events, contains(GlassFeedbackKind.selection));

        final item2Container = tester.widget<AnimatedContainer>(
          find
              .ancestor(
                of: find.text('Second Item'),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        final highlightDec = item2Container.decoration! as ShapeDecoration;
        expect(highlightDec.color, const Color(0x26FFFFFF));

        await gesture.up();
        await tester.pumpAndSettle();

        expect(activated, [2]);
        expect(find.text('Second Item'), findsNothing);
      },
    );

    testWidgets(
      'press-and-drag beyond 12pt opens immediately and release on item activates it',
      (tester) async {
        final activated = <int>[];
        await tester.pumpWidget(
          wrapApp(
            Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 40, top: 80),
                child: GlassMenu(
                  menuWidth: 220,
                  menuAlignment: GlassMenuAlignment.bottomLeft,
                  triggerBuilder: (_, toggle) => GlassButton(
                    label: 'Quick Menu',
                    height: 44,
                    onTap: toggle,
                  ),
                  items: [
                    GlassMenuItem(
                      title: 'Alpha',
                      onTap: () => activated.add(1),
                    ),
                    GlassMenuItem(title: 'Beta', onTap: () => activated.add(2)),
                  ],
                ),
              ),
            ),
          ),
        );

        final triggerCenter = tester.getCenter(find.text('Quick Menu'));
        final gesture = await tester.startGesture(triggerCenter);
        await gesture.moveBy(const Offset(0, 16));
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.text('Alpha'), findsOneWidget);
        expect(find.text('Beta'), findsOneWidget);

        await gesture.moveTo(tester.getCenter(find.text('Beta')));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(activated, [2]);
        expect(find.text('Beta'), findsNothing);
      },
    );

    testWidgets(
      'press-and-hold and releasing on trigger without dragging keeps menu open',
      (tester) async {
        final activated = <int>[];
        await tester.pumpWidget(
          wrapApp(
            Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 40, top: 80),
                child: GlassMenu(
                  menuWidth: 220,
                  menuAlignment: GlassMenuAlignment.bottomLeft,
                  triggerBuilder: (_, toggle) => GlassButton(
                    label: 'Hold Menu',
                    height: 44,
                    onTap: toggle,
                  ),
                  items: [
                    GlassMenuItem(
                      title: 'Option One',
                      onTap: () => activated.add(1),
                    ),
                    GlassMenuItem(
                      title: 'Option Two',
                      onTap: () => activated.add(2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        final triggerCenter = tester.getCenter(find.text('Hold Menu'));
        final gesture = await tester.startGesture(triggerCenter);
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();

        expect(find.text('Option One'), findsOneWidget);

        await gesture.up();
        await tester.pumpAndSettle();

        expect(activated, isEmpty);
        expect(find.text('Option One'), findsOneWidget);
        expect(find.text('Option Two'), findsOneWidget);
      },
    );

    testWidgets(
      'press-and-hold then dragging outside menu and releasing dismisses without activation',
      (tester) async {
        final activated = <int>[];
        await tester.pumpWidget(
          wrapApp(
            Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 40, top: 80),
                child: GlassMenu(
                  menuWidth: 220,
                  menuAlignment: GlassMenuAlignment.bottomLeft,
                  triggerBuilder: (_, toggle) => GlassButton(
                    label: 'Dismiss Menu',
                    height: 44,
                    onTap: toggle,
                  ),
                  items: [
                    GlassMenuItem(
                      title: 'Stay Hidden 1',
                      onTap: () => activated.add(1),
                    ),
                    GlassMenuItem(
                      title: 'Stay Hidden 2',
                      onTap: () => activated.add(2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        final triggerCenter = tester.getCenter(find.text('Dismiss Menu'));
        final gesture = await tester.startGesture(triggerCenter);
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();

        expect(find.text('Stay Hidden 1'), findsOneWidget);

        await gesture.moveTo(const Offset(600, 600));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(activated, isEmpty);
        expect(find.text('Stay Hidden 1'), findsNothing);
      },
    );

    testWidgets(
      'inPlaceMorph unmounts inline GlassIconButton and continuously morphs from orb to menu',
      (tester) async {
        await tester.pumpWidget(
          wrapApp(
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 24, right: 24),
                child: GlassMenu(
                  inPlaceMorph: true,
                  menuWidth: 236,
                  menuAlignment: GlassMenuAlignment.bottomRight,
                  semanticLabel: 'Morph Menu',
                  triggerBuilder: (_, toggle) => GlassIconButton(
                    size: 44,
                    semanticLabel: 'Morph Trigger',
                    icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
                    onPressed: toggle,
                  ),
                  items: [
                    GlassMenuItem(
                      title: 'Newest',
                      isSelected: true,
                      onTap: () {},
                    ),
                    GlassMenuItem(title: 'Oldest', onTap: () {}),
                  ],
                ),
              ),
            ),
            highContrast: false,
          ),
        );

        expect(find.byType(GlassIconButton), findsOneWidget);
        final triggerRect = tester.getRect(find.byType(GlassIconButton));
        expect(triggerRect.size, const Size(44, 44));

        await tester.tap(find.byType(GlassIconButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 55));

        expect(find.byType(GlassIconButton), findsNothing);

        final morphingRect = tester.getRect(find.byType(LiquidGlass).first);
        expect(morphingRect.width, greaterThan(triggerRect.width));
        expect(morphingRect.width, lessThan(236.0));
        expect(morphingRect.right, closeTo(triggerRect.right, 1.5));

        await tester.pumpAndSettle();
        expect(find.byType(GlassIconButton), findsNothing);
        final settledRect = tester.getRect(find.byType(LiquidGlass).first);
        expect(settledRect.width, closeTo(236.0, 1.0));
        expect(settledRect.right, closeTo(triggerRect.right, 1.5));

        await tester.tap(find.text('Oldest'));
        await tester.pumpAndSettle();
        expect(find.byType(GlassIconButton), findsOneWidget);
      },
    );

    testWidgets(
      'inPlaceMorph with morphSourceKey expands from enclosing pill and reports overlay activity',
      (tester) async {
        final pillKey = GlobalKey();
        final activeEvents = <bool>[];
        var overlayActive = false;

        await tester.pumpWidget(
          wrapApp(
            StatefulBuilder(
              builder: (context, setState) {
                final row = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(CupertinoIcons.search),
                    ),
                    const SizedBox(width: 8),
                    GlassMenu(
                      inPlaceMorph: true,
                      morphSourceKey: pillKey,
                      menuWidth: 236,
                      menuAlignment: GlassMenuAlignment.bottomRight,
                      semanticLabel: 'Pill Morph Menu',
                      onOverlayActiveChanged: (active) {
                        activeEvents.add(active);
                        setState(() => overlayActive = active);
                      },
                      morphPlaceholderBuilder: (_) =>
                          const Center(child: Icon(CupertinoIcons.ellipsis)),
                      triggerBuilder: (_, toggle) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: toggle,
                        child: const SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(CupertinoIcons.ellipsis),
                        ),
                      ),
                      items: [
                        GlassMenuItem(
                          title: 'Newest',
                          isSelected: true,
                          onTap: () {},
                        ),
                        GlassMenuItem(title: 'Oldest', onTap: () {}),
                      ],
                    ),
                  ],
                );

                return Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 24, right: 24),
                    child: SizedBox(
                      key: pillKey,
                      width: 116,
                      height: 44,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (!overlayActive)
                            const Positioned.fill(
                              child: GlassContainer(child: SizedBox.expand()),
                            ),
                          IgnorePointer(
                            ignoring: overlayActive,
                            child: Opacity(
                              opacity: overlayActive ? 0 : 1,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                child: row,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            highContrast: false,
          ),
        );

        final pillRect = tester.getRect(find.byKey(pillKey));
        expect(pillRect.size, const Size(116, 44));
        expect(activeEvents, isEmpty);

        await tester.tap(find.byIcon(CupertinoIcons.ellipsis));
        await tester.pump();
        expect(activeEvents, [true]);

        await tester.pump(const Duration(milliseconds: 55));
        final morphingRect = tester.getRect(find.byType(LiquidGlass).first);
        expect(morphingRect.width, greaterThan(116.0));
        expect(morphingRect.width, lessThan(236.0));
        expect(morphingRect.right, closeTo(pillRect.right, 1.5));

        await tester.pumpAndSettle();
        final settledRect = tester.getRect(find.byType(LiquidGlass).first);
        expect(settledRect.width, closeTo(236.0, 1.0));
        expect(settledRect.right, closeTo(pillRect.right, 1.5));
        expect(activeEvents, [true]);

        await tester.tap(find.text('Oldest'));
        await tester.pumpAndSettle();
        expect(activeEvents, [true, false]);
      },
    );
  });

  group('Anchored overlay lifecycle & focus restoration', () {
    testWidgets(
      'interrupted open/close/reopen and anchor disposal do not throw',
      (tester) async {
        final menuController = GlassMenuController();
        final popoverController = GlassPopoverController();
        final showAnchors = ValueNotifier<bool>(true);
        addTearDown(showAnchors.dispose);

        await tester.pumpWidget(
          wrapApp(
            ValueListenableBuilder<bool>(
              valueListenable: showAnchors,
              builder: (context, visible, _) => visible
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GlassMenu(
                          controller: menuController,
                          trigger: const SizedBox(
                            width: 80,
                            height: 40,
                            child: Text('Menu Anchor'),
                          ),
                          items: [GlassMenuItem(title: 'Entry', onTap: () {})],
                        ),
                        GlassPopover(
                          controller: popoverController,
                          trigger: const SizedBox(
                            width: 80,
                            height: 40,
                            child: Text('Popover Anchor'),
                          ),
                          contentBuilder: (_, _) => const Text('Popover Body'),
                        ),
                        GlassContextMenu(
                          actions: [
                            GlassContextMenuAction(
                              child: const Text('Action'),
                              onPressed: () {},
                            ),
                          ],
                          child: const SizedBox(
                            width: 120,
                            height: 40,
                            child: Text('Ctx Anchor'),
                          ),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        );

        menuController.open();
        await tester.pump();
        menuController.close();
        await tester.pump(const Duration(milliseconds: 40));
        menuController.open();
        await tester.pump(const Duration(milliseconds: 40));
        popoverController.open();
        await tester.pump();

        showAnchors.value = false;
        await tester.pumpAndSettle();
        expect(find.text('Entry'), findsNothing);
        expect(find.text('Popover Body'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'restores focus to previously focused node on Escape dismissal',
      (tester) async {
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);
        final menuController = GlassMenuController();

        await tester.pumpWidget(
          wrapApp(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 240,
                  child: GlassTextField(
                    focusNode: focusNode,
                    placeholder: 'Field',
                  ),
                ),
                GlassMenu(
                  controller: menuController,
                  trigger: const SizedBox(
                    width: 80,
                    height: 40,
                    child: Text('Menu Focus'),
                  ),
                  items: [GlassMenuItem(title: 'Choice', onTap: () {})],
                ),
              ],
            ),
          ),
        );

        focusNode.requestFocus();
        await tester.pump();
        expect(focusNode.hasFocus, isTrue);

        menuController.open();
        await tester.pumpAndSettle();
        expect(find.text('Choice'), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Choice'), findsNothing);
        expect(focusNode.hasFocus, isTrue);
      },
    );

    testWidgets(
      'GlassMenuItem pushing an opaque MaterialPageRoute leaves no zombie overlay (standalone and hosted)',
      (tester) async {
        for (final hosted in [false, true]) {
          var routeTaps = 0;
          await tester.pumpWidget(
            GlassTheme(
              data: const GlassThemeData(
                profile: GlassOpticalProfile.clear,
                feedback: NoopGlassFeedback(),
              ),
              child: MaterialApp(
                theme: ThemeData.dark(),
                home: Scaffold(
                  body: Builder(
                    builder: (hostCtx) {
                      final menu = GlassMenu(
                        inPlaceMorph: true,
                        triggerBuilder: (_, toggle) =>
                            GlassButton(label: 'More Menu', onTap: toggle),
                        items: [
                          GlassMenuItem(
                            title: 'Open Page',
                            onTap: () {
                              Navigator.of(hostCtx).push(
                                MaterialPageRoute<void>(
                                  builder: (routeCtx) => Scaffold(
                                    body: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          ElevatedButton(
                                            onPressed: () => routeTaps++,
                                            child: const Text('Page Button'),
                                          ),
                                          ElevatedButton(
                                            onPressed: () =>
                                                Navigator.of(routeCtx).pop(),
                                            child: const Text('Back'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      );
                      return Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: hosted
                              ? GlassMorphPillHost(child: menu)
                              : menu,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('More Menu'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Open Page'));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Page Button'));
          await tester.pump();
          expect(routeTaps, 1);

          await tester.tap(find.text('Back'));
          await tester.pumpAndSettle();
          expect(find.text('More Menu'), findsOneWidget);
          expect(find.text('Open Page'), findsNothing);

          // Re-open menu after popping back to confirm overlay state is clean.
          await tester.tap(find.text('More Menu'));
          await tester.pumpAndSettle();
          expect(find.text('Open Page'), findsOneWidget);
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();
          expect(find.text('Open Page'), findsNothing);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'disabling TickerMode while dragging across a GlassMenuItem throws no build-phase exception',
      (tester) async {
        final tickersEnabled = ValueNotifier<bool>(true);
        addTearDown(tickersEnabled.dispose);

        await tester.pumpWidget(
          wrapApp(
            ValueListenableBuilder<bool>(
              valueListenable: tickersEnabled,
              builder: (_, enabled, _) => TickerMode(
                enabled: enabled,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 40, top: 80),
                    child: GlassMenu(
                      menuWidth: 220,
                      menuAlignment: GlassMenuAlignment.bottomLeft,
                      triggerBuilder: (_, toggle) => GlassButton(
                        label: 'Drag Menu',
                        height: 44,
                        onTap: toggle,
                      ),
                      items: [
                        GlassMenuItem(title: 'First', onTap: () {}),
                        GlassMenuItem(title: 'Second', onTap: () {}),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        final gesture = await tester.startGesture(
          tester.getCenter(find.text('Drag Menu')),
        );
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();

        await gesture.moveTo(tester.getCenter(find.text('Second')));
        await tester.pump();

        tickersEnabled.value = false;
        await tester.pumpAndSettle();
        expect(find.text('Second'), findsNothing);
        expect(tester.takeException(), isNull);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'disabling TickerMode mid-morph with a keyed standalone trigger avoids duplicate-key crash',
      (tester) async {
        final triggerContentKey = GlobalKey();
        final tickersEnabled = ValueNotifier<bool>(true);
        addTearDown(tickersEnabled.dispose);

        await tester.pumpWidget(
          wrapApp(
            ValueListenableBuilder<bool>(
              valueListenable: tickersEnabled,
              builder: (_, enabled, _) => TickerMode(
                enabled: enabled,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 24, left: 24),
                    child: GlassMenu(
                      inPlaceMorph: true,
                      menuWidth: 220,
                      triggerBuilder: (_, toggle) => GlassButton.custom(
                        height: 44,
                        onTap: toggle,
                        child: Text(
                          'Keyed Menu Trigger',
                          key: triggerContentKey,
                        ),
                      ),
                      items: [GlassMenuItem(title: 'Entry', onTap: () {})],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Keyed Menu Trigger'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 24));

        tickersEnabled.value = false;
        await tester.pumpAndSettle();
        expect(find.text('Entry'), findsNothing);
        expect(find.byKey(triggerContentKey), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'standalone selected GlassMenuItem uses accent and dims checkmark when disabled',
      (tester) async {
        await tester.pumpWidget(
          wrapCupertinoApp(
            const Column(
              children: [
                GlassMenuItem(title: 'Enabled', isSelected: true),
                GlassMenuItem(
                  title: 'Disabled',
                  isSelected: true,
                  enabled: false,
                ),
                GlassMenuItem(
                  title: 'Disabled Destructive',
                  isSelected: true,
                  isDestructive: true,
                  enabled: false,
                ),
              ],
            ),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(brightness: Brightness.dark),
          ),
        );
        final icons = tester
            .widgetList<Icon>(find.byIcon(CupertinoIcons.checkmark_alt))
            .toList();
        expect(icons, hasLength(3));
        expect(
          find.ancestor(
            of: find.byWidget(icons[0]),
            matching: find.byType(GlassVibrantTint),
          ),
          findsOneWidget,
        );
        expect(icons[1].color, GlassColors.dark.accent.withValues(alpha: 0.42));
        expect(
          icons[2].color,
          GlassColors.dark.destructive.withValues(alpha: 0.42),
        );

        await tester.pumpWidget(
          wrapCupertinoApp(
            const GlassMenuItem(title: 'Enabled', isSelected: true),
            rootBrightness: Brightness.dark,
            theme: const GlassThemeData(
              brightness: Brightness.dark,
              reduceTransparency: true,
            ),
          ),
        );
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );
  });
}
