import 'package:widgetbook/widgetbook.dart';

import 'main.directories.g.dart';

/// Interactive, gesture-only, or trigger-only catalog paths excluded from
/// deterministic snapshot goldens and native visual-diff baselines.
const Set<String> excludedSnapshotPaths = {
  'adaptive/glasspinchcolumnzoom/pinch',
  'materials/glasscontainer/playground',
  'motion/glassmaterialize/reveal',
  'motion/glassmorphcontainer/expand',
  'motion/glassscrolledgeeffect/scroll',
  'presentations/glasscontextmenu/long-press',
  'presentations/glassdialog/destructive-action',
  'presentations/glassmenu/actions',
  'presentations/glassmodalsheet/open-sheet',
  'presentations/glasspopover/inspector',
  'reader/adaptivemangareader/in-memory',
  'reader/mangapagecontextmenuhost/page-actions',
};

/// Themes captured for every deterministic snapshot scenario.
const List<String> snapshotThemes = ['Light', 'Dark'];

/// Returns snapshot-eligible catalog use cases sorted by route path.
///
/// When [filter] is provided, only use cases whose path contains [filter]
/// (case-insensitive) are returned.
List<WidgetbookUseCase> snapshotUseCases({String? filter}) {
  final needle = filter?.trim().toLowerCase() ?? '';
  final root = WidgetbookRoot(children: directories);
  final cases = root.leaves
      .whereType<WidgetbookUseCase>()
      .where((useCase) => !excludedSnapshotPaths.contains(useCase.path))
      .where(
        (useCase) =>
            needle.isEmpty || useCase.path.toLowerCase().contains(needle),
      )
      .toList();
  cases.sort((a, b) => a.path.compareTo(b.path));
  return cases;
}

/// Converts a Widgetbook use-case [path] and [theme] into a deterministic
/// filesystem-safe filename stem without extension.
String snapshotFileStem(String path, String theme) {
  return '$path/${theme.toLowerCase()}'
      .toLowerCase()
      .replaceAll('/', '__')
      .replaceAll(RegExp(r'[^a-z0-9_-]'), '_');
}

/// Builds a Widgetbook preview route URL with properly encoded `ThemeAddon`
/// query syntax (`{name:Dark}` / `{name:Light}`).
String catalogPreviewRoute(String path, String theme) =>
    '/?path=$path&theme=${FieldCodec.encodeQueryGroup({'name': theme})}&preview';
