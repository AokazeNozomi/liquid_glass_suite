import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as book;

@book.UseCase(name: 'Tabs', type: GlassTabBar, path: 'Navigation')
Widget tabs(BuildContext context) => const _TabBarFixture(showBadge: false);

@book.UseCase(name: 'With badge', type: GlassTabBar, path: 'Navigation')
Widget tabsWithBadge(BuildContext context) =>
    const _TabBarFixture(showBadge: true);

class _TabBarFixture extends StatefulWidget {
  const _TabBarFixture({required this.showBadge});

  final bool showBadge;

  @override
  State<_TabBarFixture> createState() => _TabBarFixtureState();
}

class _TabBarFixtureState extends State<_TabBarFixture> {
  var _selected = 0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: SizedBox(
      width: 390,
      child: GlassTabBar(
        selectedIndex: _selected,
        onSelected: (index) => setState(() => _selected = index),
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
        trailingAction: GlassIconButton(
          icon: const Icon(CupertinoIcons.search),
          size: 56,
          semanticLabel: 'Search',
          onPressed: () {},
        ),
      ),
    ),
  );
}
