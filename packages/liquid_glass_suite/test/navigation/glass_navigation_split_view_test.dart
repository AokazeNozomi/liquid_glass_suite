import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

import '../test_harness.dart';

class _CounterProbe extends StatefulWidget {
  const _CounterProbe({super.key, required this.label});

  final String label;

  @override
  State<_CounterProbe> createState() => _CounterProbeState();
}

class _CounterProbeState extends State<_CounterProbe> {
  int count = 0;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      onPressed: () => setState(() => count++),
      child: Text('${widget.label}:$count'),
    );
  }
}

GlassSidebar<int> _buildSidebar({int selected = 0}) {
  return GlassSidebar<int>(
    sections: const [
      GlassSidebarSection<int>(
        items: [
          GlassSidebarItem<int>(
            value: 0,
            icon: Icon(CupertinoIcons.house),
            label: 'Home',
          ),
          GlassSidebarItem<int>(
            value: 1,
            icon: Icon(CupertinoIcons.gear),
            label: 'Settings',
          ),
        ],
      ),
    ],
    selectedValue: selected,
    onSelected: (_) {},
  );
}

void main() {
  group('GlassNavigationSplitView', () {
    testWidgets(
      'wide viewport shows floating sidebar alongside detail and updates clearance on visibility change',
      (tester) async {
        GlassSplitViewScope? observedScope;
        var visibility = GlassSplitViewColumnVisibility.automatic;

        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 900,
                height: 600,
                child: GlassNavigationSplitView(
                  sidebarWidth: 280,
                  sidebarInsets: const EdgeInsets.all(12),
                  columnVisibility: visibility,
                  onColumnVisibilityChanged: (next) {
                    setState(() => visibility = next);
                  },
                  sidebar: _buildSidebar(),
                  detail: Builder(
                    builder: (context) {
                      observedScope = GlassSplitViewScope.of(context);
                      return const ColoredBox(
                        key: ValueKey('detail-box'),
                        color: CupertinoColors.systemBlue,
                        child: Text('Detail Body'),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(BackdropGroup), findsOneWidget);
        expect(observedScope, isNotNull);
        expect(observedScope!.isCompact, isFalse);
        expect(observedScope!.isSidebarVisible, isTrue);
        expect(observedScope!.sidebarClearance, 304.0);

        final detailRect = tester.getRect(
          find.byKey(const ValueKey('detail-box')),
        );
        final sidebarRect = tester.getRect(find.byType(GlassSidebar<int>));
        expect(detailRect.left, 0.0);
        expect(sidebarRect.left, 12.0);
        expect(sidebarRect.width, 280.0);

        // Hide sidebar via scope callback.
        observedScope!.showDetail();
        await tester.pumpAndSettle();

        expect(visibility, GlassSplitViewColumnVisibility.detailOnly);
        expect(observedScope!.isSidebarVisible, isFalse);
        expect(observedScope!.sidebarClearance, 0.0);
        final hiddenSidebarRect = tester.getRect(
          find.byType(GlassSidebar<int>),
        );
        expect(hiddenSidebarRect.right, lessThanOrEqualTo(0.0));

        // Toggle back open.
        observedScope!.toggleSidebar();
        await tester.pumpAndSettle();
        expect(visibility, GlassSplitViewColumnVisibility.all);
        expect(observedScope!.isSidebarVisible, isTrue);
        expect(observedScope!.sidebarClearance, 304.0);
      },
    );

    testWidgets(
      'overlaySidebar: false shifts detail start edge by sidebarClearance',
      (tester) async {
        await tester.pumpWidget(
          wrapCupertinoApp(
            SizedBox(
              width: 900,
              height: 600,
              child: GlassNavigationSplitView(
                sidebarWidth: 280,
                sidebarInsets: const EdgeInsets.all(12),
                overlaySidebar: false,
                sidebar: _buildSidebar(),
                detail: const ColoredBox(
                  key: ValueKey('detail-box'),
                  color: CupertinoColors.systemGreen,
                  child: Text('Detail'),
                ),
              ),
            ),
          ),
        );

        final detailRect = tester.getRect(
          find.byKey(const ValueKey('detail-box')),
        );
        expect(detailRect.left, 304.0);
      },
    );

    testWidgets(
      'compact viewport collapses to single column and switches via showSidebar/showDetail',
      (tester) async {
        GlassSplitViewScope? scope;

        await tester.pumpWidget(
          wrapCupertinoApp(
            SizedBox(
              width: 400,
              height: 700,
              child: GlassNavigationSplitView(
                sidebar: const Text('Sidebar Column'),
                detail: Builder(
                  builder: (context) {
                    scope = GlassSplitViewScope.of(context);
                    return const Text('Detail Column');
                  },
                ),
              ),
            ),
          ),
        );

        expect(scope!.isCompact, isTrue);
        expect(scope!.isSidebarVisible, isFalse);
        expect(scope!.sidebarClearance, 0.0);
        expect(find.text('Detail Column'), findsOneWidget);
        expect(find.text('Sidebar Column'), findsNothing);

        scope!.showSidebar();
        await tester.pumpAndSettle();
        expect(scope!.isSidebarVisible, isTrue);
        expect(find.text('Sidebar Column'), findsOneWidget);
        expect(find.text('Detail Column'), findsNothing);

        scope!.showDetail();
        await tester.pumpAndSettle();
        expect(scope!.isSidebarVisible, isFalse);
        expect(find.text('Detail Column'), findsOneWidget);
        expect(find.text('Sidebar Column'), findsNothing);
      },
    );

    testWidgets(
      'resizing 900 -> 400 -> 900 preserves state and throws no exceptions',
      (tester) async {
        final sidebarKey = GlobalKey<_CounterProbeState>();
        final detailKey = GlobalKey<_CounterProbeState>();
        var width = 900.0;
        GlassSplitViewScope? scope;

        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) => Column(
                children: [
                  CupertinoButton(
                    onPressed: () => setState(() {
                      width = width == 900.0 ? 400.0 : 900.0;
                    }),
                    child: const Text('Resize'),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: width,
                        height: 600,
                        child: GlassNavigationSplitView(
                          sidebar: _CounterProbe(
                            key: sidebarKey,
                            label: 'Side',
                          ),
                          detail: Builder(
                            builder: (context) {
                              scope = GlassSplitViewScope.of(context);
                              return _CounterProbe(
                                key: detailKey,
                                label: 'Det',
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.tap(find.text('Side:0'));
        await tester.tap(find.text('Det:0'));
        await tester.pumpAndSettle();
        expect(sidebarKey.currentState?.count, 1);
        expect(detailKey.currentState?.count, 1);

        // 900 -> 400
        await tester.tap(find.text('Resize'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(scope!.isCompact, isTrue);
        expect(sidebarKey.currentState?.count, 1);
        expect(detailKey.currentState?.count, 1);

        // 400 -> 900
        await tester.tap(find.text('Resize'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(scope!.isCompact, isFalse);
        expect(scope!.isSidebarVisible, isTrue);
        expect(sidebarKey.currentState?.count, 1);
        expect(detailKey.currentState?.count, 1);
      },
    );

    testWidgets(
      'RTL mirrors floating sidebar to the right edge and shifts detail right edge when overlaySidebar is false',
      (tester) async {
        await tester.pumpWidget(
          wrapCupertinoApp(
            Directionality(
              textDirection: TextDirection.rtl,
              child: SizedBox(
                width: 900,
                height: 600,
                child: GlassNavigationSplitView(
                  sidebarWidth: 280,
                  sidebarInsets: const EdgeInsets.all(12),
                  overlaySidebar: false,
                  sidebar: _buildSidebar(),
                  detail: const ColoredBox(
                    key: ValueKey('detail-box'),
                    color: CupertinoColors.systemIndigo,
                    child: Text('Detail RTL'),
                  ),
                ),
              ),
            ),
          ),
        );

        final splitRect = tester.getRect(find.byType(GlassNavigationSplitView));
        final sidebarRect = tester.getRect(find.byType(GlassSidebar<int>));
        final detailRect = tester.getRect(
          find.byKey(const ValueKey('detail-box')),
        );

        expect(sidebarRect.right, splitRect.right - 12.0);
        expect(detailRect.right, splitRect.right - 304.0);
      },
    );

    testWidgets(
      'respects reduceTransparency and reduceMotion with zero live shaders',
      (tester) async {
        GlassSplitViewScope? scope;
        await tester.pumpWidget(
          wrapCupertinoApp(
            SizedBox(
              width: 900,
              height: 600,
              child: GlassNavigationSplitView(
                sidebarWidth: 280,
                sidebarInsets: const EdgeInsets.all(12),
                sidebar: _buildSidebar(),
                detail: Builder(
                  builder: (context) {
                    scope = GlassSplitViewScope.of(context);
                    return const Text('Detail');
                  },
                ),
              ),
            ),
            theme: const GlassThemeData(
              reduceTransparency: true,
              reduceMotion: true,
            ),
          ),
        );

        expect(find.byType(LiquidGlass), findsNothing);
        expect(find.byType(LiquidGlassLayer), findsNothing);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.byType(AnimatedOpacity), findsNothing);

        // Single pump moves sidebar completely off-screen under reduceMotion.
        scope!.showDetail();
        await tester.pump();
        final hiddenRect = tester.getRect(find.byType(GlassSidebar<int>));
        expect(hiddenRect.right, lessThanOrEqualTo(0.0));
      },
    );

    testWidgets(
      'GlassSplitViewScope.maybeOf returns null and of throws FlutterError when missing',
      (tester) async {
        GlassSplitViewScope? maybe;
        Object? caught;

        await tester.pumpWidget(
          wrapCupertinoApp(
            Builder(
              builder: (context) {
                maybe = GlassSplitViewScope.maybeOf(context);
                try {
                  GlassSplitViewScope.of(context);
                } catch (e) {
                  caught = e;
                }
                return const SizedBox();
              },
            ),
          ),
        );

        expect(maybe, isNull);
        expect(caught, isA<FlutterError>());
      },
    );

    testWidgets(
      'excludes hidden wide sidebar from keyboard focus and activation',
      (tester) async {
        final calls = <int>[];
        await tester.pumpWidget(
          wrapCupertinoApp(
            SizedBox(
              width: 900,
              height: 600,
              child: GlassNavigationSplitView(
                columnVisibility: GlassSplitViewColumnVisibility.detailOnly,
                sidebar: GlassSidebar<int>(
                  sections: const [
                    GlassSidebarSection<int>(
                      items: [
                        GlassSidebarItem<int>(
                          value: 0,
                          icon: Icon(CupertinoIcons.house),
                          label: 'Hidden Home',
                        ),
                      ],
                    ),
                  ],
                  selectedValue: null,
                  onSelected: calls.add,
                ),
                detail: const Center(child: Text('Detail Only')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();

        final sidebarEl = tester.element(find.byType(GlassSidebar<int>));
        final focusedInsideSidebar = FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<GlassSidebar<int>>();
        expect(focusedInsideSidebar, isNull);
        expect(
          FocusManager.instance.rootScope.descendants.where(
            (n) =>
                n.canRequestFocus &&
                n.context?.findAncestorWidgetOfExactType<GlassSidebar<int>>() ==
                    sidebarEl.widget,
          ),
          isEmpty,
        );
        expect(calls, isEmpty);
      },
    );

    testWidgets(
      'keeps both panes onstage during compact slide transition and resets uncontrolled override when columnVisibility changes',
      (tester) async {
        GlassSplitViewScope? scope;
        var parentVisibility = GlassSplitViewColumnVisibility.automatic;
        late StateSetter update;

        await tester.pumpWidget(
          wrapCupertinoApp(
            StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return SizedBox(
                  width: 400,
                  height: 700,
                  child: GlassNavigationSplitView(
                    columnVisibility: parentVisibility,
                    sidebar: const Text('Sidebar Slide'),
                    detail: Builder(
                      builder: (ctx) {
                        scope = GlassSplitViewScope.of(ctx);
                        return const Text('Detail Slide');
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Detail Slide'), findsOneWidget);
        expect(find.text('Sidebar Slide'), findsNothing);

        scope!.showSidebar();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 140));
        // Mid-slide: both panes remain onstage.
        expect(find.text('Detail Slide'), findsOneWidget);
        expect(find.text('Sidebar Slide'), findsOneWidget);

        await tester.pumpAndSettle();
        // Settled: detail is offstage, sidebar visible.
        expect(find.text('Detail Slide'), findsNothing);
        expect(find.text('Sidebar Slide'), findsOneWidget);

        // Parent updating columnVisibility resets uncontrolled local override.
        update(
          () => parentVisibility = GlassSplitViewColumnVisibility.detailOnly,
        );
        await tester.pumpAndSettle();
        expect(scope!.isSidebarVisible, isFalse);
        expect(find.text('Detail Slide'), findsOneWidget);
        expect(find.text('Sidebar Slide'), findsNothing);
      },
    );
  });
}
