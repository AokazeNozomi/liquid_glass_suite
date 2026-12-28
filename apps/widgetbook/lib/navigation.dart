import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as book;

@book.UseCase(name: 'Tabs', type: GlassTabBar, path: 'Navigation')
Widget tabs(BuildContext context) => const _TabBarFixture(showBadge: false);

@book.UseCase(name: 'With badge', type: GlassTabBar, path: 'Navigation')
Widget tabsWithBadge(BuildContext context) =>
    const _TabBarFixture(showBadge: true);

@book.UseCase(name: 'Minimized', type: GlassTabBar, path: 'Navigation')
Widget tabsMinimized(BuildContext context) =>
    const _TabBarFixture(showBadge: false, minimized: true, useSearch: true);

@book.UseCase(name: 'Search active', type: GlassTabBar, path: 'Navigation')
Widget tabsSearchActive(BuildContext context) => const _TabBarFixture(
  showBadge: false,
  useSearch: true,
  isSearchActive: true,
);

@book.UseCase(name: 'With accessory', type: GlassTabBar, path: 'Navigation')
Widget tabsWithAccessory(BuildContext context) =>
    const _TabBarFixture(showBadge: true, useSearch: true, showAccessory: true);

@book.UseCase(name: 'Inline', type: GlassNavigationBar, path: 'Navigation')
Widget navBarInline(BuildContext context) => SizedBox(
  width: 390,
  child: GlassNavigationBar(
    safeAreaTop: false,
    title: const Text('Library'),
    subtitle: const Text('24 items'),
    leading: GlassIconButton(
      icon: const Icon(CupertinoIcons.chevron_back),
      semanticLabel: 'Back',
      onPressed: () {},
    ),
    trailing: [
      GlassIconButton(
        icon: const Icon(CupertinoIcons.slider_horizontal_3),
        semanticLabel: 'Filter',
        onPressed: () {},
      ),
      GlassIconButton(
        icon: const Icon(CupertinoIcons.ellipsis),
        semanticLabel: 'More',
        onPressed: () {},
      ),
    ],
  ),
);

@book.UseCase(name: 'Large title', type: GlassNavigationBar, path: 'Navigation')
Widget navBarLargeTitle(BuildContext context) => SizedBox(
  width: 390,
  child: GlassNavigationBar(
    safeAreaTop: false,
    style: GlassNavigationBarStyle.largeTitle,
    collapseProgress: 0.0,
    title: const Text('Collections'),
    trailing: [
      GlassIconButton(
        icon: const Icon(CupertinoIcons.plus),
        semanticLabel: 'Add',
        onPressed: () {},
      ),
      GlassIconButton(
        icon: const Icon(CupertinoIcons.ellipsis),
        semanticLabel: 'More',
        onPressed: () {},
      ),
    ],
  ),
);

@book.UseCase(name: 'Action clusters', type: GlassToolbar, path: 'Navigation')
Widget toolbarClusters(BuildContext context) => SizedBox(
  width: 390,
  child: GlassToolbar(
    position: GlassToolbarPosition.floating,
    clusters: [
      GlassToolbarCluster(
        children: [
          GlassIconButton(
            icon: const Icon(CupertinoIcons.share),
            semanticLabel: 'Share',
            onPressed: () {},
          ),
          GlassIconButton(
            icon: const Icon(CupertinoIcons.heart),
            semanticLabel: 'Favorite',
            onPressed: () {},
          ),
        ],
      ),
      GlassToolbarCluster(
        prominent: true,
        children: [
          GlassIconButton(
            icon: const Icon(CupertinoIcons.check_mark),
            semanticLabel: 'Done',
            onPressed: () {},
          ),
        ],
      ),
    ],
  ),
);

@book.UseCase(name: 'Library sections', type: GlassSidebar, path: 'Navigation')
Widget sidebarLibrary(BuildContext context) => const _SidebarFixture();

@book.UseCase(
  name: 'Wide split',
  type: GlassNavigationSplitView,
  path: 'Navigation',
)
Widget splitViewWide(BuildContext context) =>
    const _SplitViewFixture(width: 760, height: 480);

@book.UseCase(
  name: 'Compact',
  type: GlassNavigationSplitView,
  path: 'Navigation',
)
Widget splitViewCompact(BuildContext context) =>
    const _SplitViewFixture(width: 390, height: 480);

class _TabBarFixture extends StatefulWidget {
  const _TabBarFixture({
    required this.showBadge,
    this.minimized,
    this.useSearch = false,
    this.isSearchActive,
    this.showAccessory = false,
  });

  final bool showBadge;
  final bool? minimized;
  final bool useSearch;
  final bool? isSearchActive;
  final bool showAccessory;

  @override
  State<_TabBarFixture> createState() => _TabBarFixtureState();
}

class _TabBarFixtureState extends State<_TabBarFixture> {
  var _selected = 0;

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SizedBox(
        width: 390,
        child: GlassTabBar(
          selectedIndex: _selected,
          onSelected: (index) => setState(() => _selected = index),
          minimized: widget.minimized,
          isSearchActive: widget.isSearchActive,
          search: widget.useSearch
              ? const GlassTabBarSearch(placeholder: 'Search library')
              : null,
          trailingAction: widget.useSearch
              ? null
              : GlassIconButton(
                  icon: const Icon(CupertinoIcons.search),
                  size: 56,
                  semanticLabel: 'Search',
                  onPressed: () {},
                ),
          bottomAccessory: widget.showAccessory
              ? GlassContainer(
                  height: 48,
                  shape: const LiquidRoundedSuperellipse(borderRadius: 24),
                  role: GlassSurfaceRole.chrome,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: InheritedGlassSurfaceStyle(
                    surfaceStyle: GlassSurfaceStyle.solid,
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.music_note_2,
                          size: 18,
                          color: colors.labelPrimary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Nightfall Suite',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: colors.labelPrimary,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                        Icon(
                          CupertinoIcons.play_fill,
                          size: 18,
                          color: colors.labelPrimary,
                        ),
                      ],
                    ),
                  ),
                )
              : null,
          items: [
            const GlassTabItem(
              icon: Icon(CupertinoIcons.house),
              activeIcon: Icon(CupertinoIcons.house_fill),
              label: 'Home',
            ),
            GlassTabItem(
              icon: const Icon(CupertinoIcons.book),
              activeIcon: const Icon(CupertinoIcons.book_fill),
              label: 'Library',
              badgeCount: widget.showBadge ? 5 : null,
            ),
            const GlassTabItem(
              icon: Icon(CupertinoIcons.gear),
              activeIcon: Icon(CupertinoIcons.gear_solid),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarFixture extends StatefulWidget {
  const _SidebarFixture();

  @override
  State<_SidebarFixture> createState() => _SidebarFixtureState();
}

class _SidebarFixtureState extends State<_SidebarFixture> {
  var _selected = 'recents';

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    return SizedBox(
      height: 400,
      child: GlassSidebar<String>(
        selectedValue: _selected,
        onSelected: (value) => setState(() => _selected = value),
        header: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Text(
            'Vault',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: colors.labelPrimary,
              decoration: TextDecoration.none,
            ),
          ),
        ),
        sections: const [
          GlassSidebarSection<String>(
            title: 'Library',
            collapsible: true,
            items: [
              GlassSidebarItem<String>(
                value: 'recents',
                icon: Icon(CupertinoIcons.clock),
                activeIcon: Icon(CupertinoIcons.clock_fill),
                label: 'Recents',
                badgeCount: 12,
              ),
              GlassSidebarItem<String>(
                value: 'favorites',
                icon: Icon(CupertinoIcons.heart),
                activeIcon: Icon(CupertinoIcons.heart_fill),
                label: 'Favorites',
              ),
            ],
          ),
          GlassSidebarSection<String>(
            title: 'Collections',
            collapsible: true,
            items: [
              GlassSidebarItem<String>(
                value: 'reading',
                icon: Icon(CupertinoIcons.book),
                activeIcon: Icon(CupertinoIcons.book_fill),
                label: 'Reading List',
                badgeCount: 140,
              ),
              GlassSidebarItem<String>(
                value: 'archive',
                icon: Icon(CupertinoIcons.archivebox),
                label: 'Archive',
                enabled: false,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SplitViewFixture extends StatefulWidget {
  const _SplitViewFixture({required this.width, required this.height});

  final double width;
  final double height;

  @override
  State<_SplitViewFixture> createState() => _SplitViewFixtureState();
}

class _SplitViewFixtureState extends State<_SplitViewFixture> {
  var _selected = 'recents';

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: GlassNavigationSplitView(
        sidebar: GlassSidebar<String>(
          selectedValue: _selected,
          onSelected: (value) => setState(() => _selected = value),
          sections: const [
            GlassSidebarSection<String>(
              title: 'Browse',
              items: [
                GlassSidebarItem<String>(
                  value: 'recents',
                  icon: Icon(CupertinoIcons.clock),
                  activeIcon: Icon(CupertinoIcons.clock_fill),
                  label: 'Recents',
                ),
                GlassSidebarItem<String>(
                  value: 'favorites',
                  icon: Icon(CupertinoIcons.heart),
                  activeIcon: Icon(CupertinoIcons.heart_fill),
                  label: 'Favorites',
                ),
              ],
            ),
          ],
        ),
        detail: Builder(
          builder: (ctx) {
            final scope = GlassSplitViewScope.of(ctx);
            return Padding(
              padding: EdgeInsetsDirectional.only(
                start: scope.sidebarClearance + 16,
                end: 16,
                top: 16,
                bottom: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GlassNavigationBar(
                    safeAreaTop: false,
                    padding: EdgeInsets.zero,
                    title: Text(
                      _selected == 'recents' ? 'Recents' : 'Favorites',
                    ),
                    leading: scope.isCompact
                        ? GlassIconButton(
                            icon: const Icon(CupertinoIcons.sidebar_left),
                            semanticLabel: 'Show sidebar',
                            onPressed: scope.showSidebar,
                          )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Center(
                      child: Text(
                        'Detail: $_selected',
                        style: TextStyle(
                          fontSize: 16,
                          color: colors.labelPrimary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
