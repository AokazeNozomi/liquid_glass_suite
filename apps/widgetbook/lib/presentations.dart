import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as book;

@book.UseCase(name: 'Actions', type: GlassMenu, path: 'Presentations')
Widget menu(BuildContext context) => GlassMenu(
  trigger: const Icon(Icons.more_horiz),
  items: [
    header(context),
    item(context),
    divider(context),
    const GlassMenuItem(title: 'Remove', isDestructive: true),
  ],
);
@book.UseCase(name: 'Action', type: GlassMenuItem, path: 'Presentations')
Widget item(BuildContext context) => SizedBox(
  width: 220,
  child: GlassMenuItem(title: 'Duplicate', onTap: () {}),
);
@book.UseCase(
  name: 'Heading',
  type: GlassMenuSectionHeader,
  path: 'Presentations',
)
Widget header(BuildContext context) =>
    const GlassMenuSectionHeader(title: 'Document');
@book.UseCase(name: 'Separator', type: GlassMenuDivider, path: 'Presentations')
Widget divider(BuildContext context) =>
    const SizedBox(width: 220, child: GlassMenuDivider());
@book.UseCase(name: 'Sort', type: GlassPullDownButton, path: 'Presentations')
Widget pullDown(BuildContext context) => GlassPullDownButton(
  label: 'Sort',
  items: [
    for (final label in ['Name', 'Date'])
      GlassMenuItem(title: label, onTap: () {}),
  ],
);
@book.UseCase(name: 'Long press', type: GlassContextMenu, path: 'Presentations')
Widget actions(BuildContext context) => GlassContextMenu(
  actions: [
    GlassContextMenuAction(
      icon: const Icon(CupertinoIcons.doc_on_doc),
      child: const Text('Copy'),
      onPressed: () {},
    ),
    GlassContextMenuAction(
      icon: const Icon(CupertinoIcons.share),
      child: const Text('Share'),
      onPressed: () {},
    ),
    GlassContextMenuAction(
      icon: const Icon(CupertinoIcons.trash),
      isDestructive: true,
      child: const Text('Delete'),
      onPressed: () {},
    ),
  ],
  child: const GlassContainer(
    padding: EdgeInsets.all(20),
    child: Text('Touch and hold'),
  ),
);
@book.UseCase(name: 'Inspector', type: GlassPopover, path: 'Presentations')
Widget popover(BuildContext context) => GlassPopover(
  trigger: const Icon(Icons.info_outline),
  contentBuilder: (_, close) => GlassButton(label: 'Done', onTap: close),
);
@book.UseCase(name: 'Confirmation', type: GlassDialog, path: 'Presentations')
Widget dialog(BuildContext context) => GlassDialog(
  title: 'Keep changes?',
  actions: [GlassDialogAction(label: 'Save', onPressed: () {})],
);
@book.UseCase(name: 'Open sheet', type: GlassModalSheet, path: 'Presentations')
Widget sheet(BuildContext context) => GlassButton(
  label: 'Open sheet',
  onTap: () => GlassModalSheet.show(
    context: context,
    builder: (ctx) =>
        GlassButton(label: 'Dismiss', onTap: () => Navigator.of(ctx).pop()),
  ),
);

@book.UseCase(name: 'Expand', type: GlassMorphContainer, path: 'Motion')
Widget morph(BuildContext context) => const _MorphFixture();

class _MorphFixture extends StatefulWidget {
  const _MorphFixture();

  @override
  State<_MorphFixture> createState() => _MorphFixtureState();
}

class _MorphFixtureState extends State<_MorphFixture> {
  var expanded = false;

  @override
  Widget build(BuildContext context) => GlassMorphContainer(
    child: GestureDetector(
      onTap: () => setState(() => expanded = !expanded),
      child: SizedBox(
        key: ValueKey(expanded),
        width: expanded ? 260 : 120,
        height: expanded ? 140 : 52,
        child: Center(child: Text(expanded ? 'Collapse' : 'Expand')),
      ),
    ),
  );
}

@book.UseCase(name: 'Reveal', type: GlassMaterialize, path: 'Motion')
Widget reveal(BuildContext context) => const _RevealFixture();

class _RevealFixture extends StatefulWidget {
  const _RevealFixture();

  @override
  State<_RevealFixture> createState() => _RevealFixtureState();
}

class _RevealFixtureState extends State<_RevealFixture> {
  var visible = true;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      GlassMaterialize(
        visible: visible,
        child: const Icon(Icons.star, size: 80),
      ),
      GlassButton(
        label: 'Toggle',
        onTap: () => setState(() => visible = !visible),
      ),
    ],
  );
}

@book.UseCase(name: 'Halfway', type: GlassMaterializeTransition, path: 'Motion')
Widget transition(BuildContext context) => const GlassMaterializeTransition(
  animation: AlwaysStoppedAnimation(.5),
  child: Icon(Icons.star, size: 80),
);
@book.UseCase(name: 'Scroll', type: GlassScrollEdgeEffect, path: 'Motion')
Widget edge(BuildContext context) => GlassScrollEdgeEffect(
  child: ListView.builder(
    itemCount: 60,
    itemBuilder: (_, index) => ListTile(title: Text('Chapter ${index + 1}')),
  ),
);

@book.UseCase(
  name: 'Destructive action',
  type: GlassDialog,
  path: 'Presentations',
)
Widget confirm(BuildContext context) => GlassButton(
  label: 'Delete…',
  onTap: () => showGlassConfirmationDialog(
    context: context,
    title: 'Delete this item?',
    actions: [
      GlassConfirmationDialogAction(
        label: 'Delete',
        isDestructive: true,
        onPressed: () {},
      ),
    ],
  ),
);

@book.UseCase(
  name: 'Nested transition',
  type: GlassMaterializeContentScope,
  path: 'Motion',
)
Widget nested(BuildContext context) => const GlassMaterializeContentScope(
  contentOpacity: .7,
  contentSigma: 1,
  child: GlassContainer(padding: EdgeInsets.all(18), child: Text('Appearing')),
);
