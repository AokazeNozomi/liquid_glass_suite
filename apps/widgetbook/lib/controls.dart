import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as book;

@book.UseCase(name: 'Styles', type: GlassButton, path: 'Controls')
Widget buttons(BuildContext context) => Wrap(
  spacing: 12,
  runSpacing: 12,
  children: [
    for (final style in GlassButtonStyle.values)
      GlassButton(label: style.name, style: style, onTap: () {}),
    GlassButton(label: 'Disabled', enabled: false, onTap: () {}),
  ],
);

@book.UseCase(name: 'Favorite', type: GlassIconButton, path: 'Controls')
Widget iconButton(BuildContext context) => const _FavoriteButton();

class _FavoriteButton extends StatefulWidget {
  const _FavoriteButton();

  @override
  State<_FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<_FavoriteButton> {
  var favorite = true;

  @override
  Widget build(BuildContext context) => GlassIconButton(
    semanticLabel: favorite ? 'Remove from favorites' : 'Add to favorites',
    icon: favorite
        ? const Icon(Icons.favorite, color: Colors.pink)
        : const Icon(Icons.favorite_border),
    onPressed: () => setState(() => favorite = !favorite),
  );
}

@book.UseCase(name: 'Editing', type: GlassButtonGroup, path: 'Controls')
Widget group(BuildContext context) => GlassButtonGroup(
  items: [
    for (final icon in [Icons.undo, Icons.redo])
      GlassButtonGroupItem(icon: Icon(icon), onPressed: () {}),
  ],
);

@book.UseCase(name: 'Off', type: GlassSwitch, path: 'Controls')
Widget toggle(BuildContext context) => switchFixture(false);
@book.UseCase(name: 'On', type: GlassSwitch, path: 'Controls')
Widget selected(BuildContext context) => switchFixture(true);
@book.UseCase(name: 'Disabled', type: GlassSwitch, path: 'Controls')
Widget disabled(BuildContext context) =>
    const GlassSwitch(value: true, onChanged: null);

Widget switchFixture(bool initial) {
  var value = initial;
  return StatefulBuilder(
    builder: (_, update) => GlassSwitch(
      value: value,
      onChanged: (next) => update(() => value = next),
    ),
  );
}

@book.UseCase(name: 'Volume', type: GlassSlider, path: 'Controls')
Widget slider(BuildContext context) {
  var value = .45;
  return SizedBox(
    width: 300,
    child: StatefulBuilder(
      builder: (_, update) => GlassSlider(
        value: value,
        onChanged: (next) => update(() => value = next),
      ),
    ),
  );
}

@book.UseCase(name: 'Period', type: GlassSegmentedControl, path: 'Controls')
Widget segments(BuildContext context) {
  var value = 1;
  return SizedBox(
    width: 320,
    child: StatefulBuilder(
      builder: (_, update) => GlassSegmentedControl(
        segments: const [
          GlassSegment(label: 'Day'),
          GlassSegment(label: 'Week'),
          GlassSegment(label: 'Year'),
        ],
        selectedIndex: value,
        onSegmentSelected: (next) => update(() => value = next),
      ),
    ),
  );
}

@book.UseCase(name: 'Library', type: GlassSearchBar, path: 'Inputs')
Widget search(BuildContext context) =>
    const SizedBox(width: 320, child: GlassSearchBar());
@book.UseCase(name: 'Name', type: GlassTextField, path: 'Inputs')
Widget field(BuildContext context) =>
    const SizedBox(width: 320, child: GlassTextField());
@book.UseCase(name: 'Secure', type: GlassPasswordField, path: 'Inputs')
Widget secure(BuildContext context) =>
    const SizedBox(width: 320, child: GlassPasswordField());
@book.UseCase(name: 'Language', type: GlassPicker, path: 'Inputs')
Widget picker(BuildContext context) =>
    const SizedBox(width: 320, child: GlassPicker(value: 'English'));

@book.UseCase(
  name: 'Playground',
  type: GlassContainer,
  path: 'Materials',
  cloudExclude: true,
)
Widget material(BuildContext context) => GlassContainer(
  profile: context.knobs.object.dropdown(
    label: 'Profile',
    options: GlassOpticalProfile.values,
  ),
  width: 260,
  height: 140,
  alignment: Alignment.center,
  child: Text(
    context.knobs.string(label: 'Label', initialValue: 'Liquid Glass'),
  ),
);
@book.UseCase(name: 'Shared surface', type: GlassLayer, path: 'Materials')
Widget layer(BuildContext context) => const GlassLayer(
  child: GlassContainer(
    width: 240,
    height: 100,
    alignment: Alignment.center,
    child: Text('Shared layer'),
  ),
);
@book.UseCase(name: 'Settings', type: GlassGroupedSection, path: 'Containers')
Widget section(BuildContext context) => SizedBox(
  width: 340,
  child: GlassGroupedSection(
    children: [
      row(context),
      const GlassListTile(title: Text('Downloads')),
    ],
  ),
);
@book.UseCase(name: 'Settings row', type: GlassListTile, path: 'Containers')
Widget row(BuildContext context) =>
    const GlassListTile(title: Text('Notifications'));

@book.UseCase(name: 'Profiles', type: GlassContainer, path: 'Materials')
Widget profiles(BuildContext context) => Wrap(
  spacing: 12,
  runSpacing: 12,
  children: [
    for (final profile in GlassOpticalProfile.values)
      GlassContainer(
        profile: profile,
        width: 140,
        height: 96,
        alignment: Alignment.center,
        child: Text(profile.name),
      ),
  ],
);

@book.UseCase(
  name: 'Solid controls',
  type: InheritedGlassSurfaceStyle,
  path: 'Materials',
)
Widget solid(BuildContext context) => InheritedGlassSurfaceStyle(
  surfaceStyle: GlassSurfaceStyle.solid,
  child: section(context),
);

@book.UseCase(name: 'Accent', type: GlassTheme, path: 'Materials')
Widget accent(BuildContext context) => GlassTheme(
  data: const GlassThemeData(accentColor: Colors.orange),
  child: selected(context),
);
