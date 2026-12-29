// dart format width=80
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_import, prefer_relative_imports, directives_ordering

// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AppGenerator
// **************************************************************************

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:glass_catalog/adaptive.dart' as _glass_catalog_adaptive;
import 'package:glass_catalog/controls.dart' as _glass_catalog_controls;
import 'package:glass_catalog/media.dart' as _glass_catalog_media;
import 'package:glass_catalog/navigation.dart' as _glass_catalog_navigation;
import 'package:glass_catalog/presentations.dart'
    as _glass_catalog_presentations;
import 'package:glass_catalog/reader.dart' as _glass_catalog_reader;
import 'package:widgetbook/widgetbook.dart' as _widgetbook;

final directories = <_widgetbook.WidgetbookNode>[
  _widgetbook.WidgetbookFolder(
    name: 'Adaptive',
    children: [
      _widgetbook.WidgetbookComponent(
        name: 'FannedFolderCard',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Folder',
            builder: _glass_catalog_adaptive.folder,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'FoldSafeCenter',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Centered',
            builder: _glass_catalog_adaptive.safe,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassDropZone',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Files',
            builder: _glass_catalog_adaptive.drop,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassEmptyState',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Library',
            builder: _glass_catalog_adaptive.empty,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassFloatingProgressPill',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Import',
            builder: _glass_catalog_adaptive.progress,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassIcon',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Sidebar',
            builder: _glass_catalog_adaptive.glyph,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassPinchColumnZoom',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Pinch',
            builder: _glass_catalog_adaptive.pinch,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassSelectionHalo',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Selected',
            builder: _glass_catalog_adaptive.halo,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassTitlePill',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Library',
            builder: _glass_catalog_adaptive.title,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'HingeSplitDeckLayout',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Split view',
            builder: _glass_catalog_adaptive.split,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'MinimalistMasonryGrid',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Shelves',
            builder: _glass_catalog_adaptive.shelves,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'StudioAdaptiveBackdrop',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Automatic',
            builder: _glass_catalog_adaptive.automatic,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'StudioAlabasterBackdrop',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Light',
            builder: _glass_catalog_adaptive.light,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'StudioGraphiteBackdrop',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Dark',
            builder: _glass_catalog_adaptive.dark,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'VisionActionControl',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Tools',
            builder: _glass_catalog_adaptive.vision,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'ZoomableMediaViewport',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Viewport',
            builder: _glass_catalog_adaptive.viewport,
          ),
        ],
      ),
    ],
  ),
  _widgetbook.WidgetbookFolder(
    name: 'Containers',
    children: [
      _widgetbook.WidgetbookComponent(
        name: 'GlassGroupedSection',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Settings',
            builder: _glass_catalog_controls.section,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassListTile',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Settings row',
            builder: _glass_catalog_controls.row,
          ),
        ],
      ),
    ],
  ),
  _widgetbook.WidgetbookFolder(
    name: 'Controls',
    children: [
      _widgetbook.WidgetbookComponent(
        name: 'GlassButton',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Styles',
            builder: _glass_catalog_controls.buttons,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassButtonGroup',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Editing',
            builder: _glass_catalog_controls.group,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassIconButton',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Favorite',
            builder: _glass_catalog_controls.iconButton,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassSegmentedControl',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Period',
            builder: _glass_catalog_controls.segments,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassSlider',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Volume',
            builder: _glass_catalog_controls.slider,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassSwitch',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Disabled',
            builder: _glass_catalog_controls.disabled,
          ),
          _widgetbook.WidgetbookUseCase(
            name: 'Off',
            builder: _glass_catalog_controls.toggle,
          ),
          _widgetbook.WidgetbookUseCase(
            name: 'On',
            builder: _glass_catalog_controls.selected,
          ),
        ],
      ),
    ],
  ),
  _widgetbook.WidgetbookFolder(
    name: 'Inputs',
    children: [
      _widgetbook.WidgetbookComponent(
        name: 'GlassPasswordField',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Secure',
            builder: _glass_catalog_controls.secure,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassPicker',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Language',
            builder: _glass_catalog_controls.picker,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassSearchBar',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Library',
            builder: _glass_catalog_controls.search,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassTextField',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Name',
            builder: _glass_catalog_controls.field,
          ),
        ],
      ),
    ],
  ),
  _widgetbook.WidgetbookFolder(
    name: 'Materials',
    children: [
      _widgetbook.WidgetbookComponent(
        name: 'GlassContainer',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Playground',
            builder: _glass_catalog_controls.material,
          ),
          _widgetbook.WidgetbookUseCase(
            name: 'Profiles',
            builder: _glass_catalog_controls.profiles,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassLayer',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Shared surface',
            builder: _glass_catalog_controls.layer,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassTheme',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Accent',
            builder: _glass_catalog_controls.accent,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'InheritedGlassSurfaceStyle',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Solid controls',
            builder: _glass_catalog_controls.solid,
          ),
        ],
      ),
    ],
  ),
  _widgetbook.WidgetbookFolder(
    name: 'Media',
    children: [
      _widgetbook.WidgetbookComponent(
        name: 'AudioMiniPlayerBar',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Mini player',
            builder: _glass_catalog_media.miniPlayer,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'AudioStudioCrystalDock',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Audio',
            builder: _glass_catalog_media.audio,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'ClipBookmarksPopoverContent',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Saved clip',
            builder: _glass_catalog_media.clips,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'CompactVideoTransportDock',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Video',
            builder: _glass_catalog_media.video,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'DualCaptionsMenu',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Languages',
            builder: _glass_catalog_media.captions,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'LiquidGlassVideoScrubber',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Timeline',
            builder: _glass_catalog_media.timeline,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'MediaActionPlatter',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Extended tools',
            builder: _glass_catalog_media.extendedTools,
          ),
          _widgetbook.WidgetbookUseCase(
            name: 'Playback tools',
            builder: _glass_catalog_media.tools,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'MediaDockWingPill',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Speed',
            builder: _glass_catalog_media.speed,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'MediaSplitDeck',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Clips and transcript',
            builder: _glass_catalog_media.deck,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'MediaTransportRow',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Playback',
            builder: _glass_catalog_media.transport,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'SyncedLyricsView',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Transcript',
            builder: _glass_catalog_media.lyrics,
          ),
        ],
      ),
    ],
  ),
  _widgetbook.WidgetbookFolder(
    name: 'Motion',
    children: [
      _widgetbook.WidgetbookComponent(
        name: 'GlassMaterialize',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Reveal',
            builder: _glass_catalog_presentations.reveal,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassMaterializeContentScope',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Nested transition',
            builder: _glass_catalog_presentations.nested,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassMaterializeTransition',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Halfway',
            builder: _glass_catalog_presentations.transition,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassMorphContainer',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Expand',
            builder: _glass_catalog_presentations.morph,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassScrollEdgeEffect',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Scroll',
            builder: _glass_catalog_presentations.edge,
          ),
        ],
      ),
    ],
  ),
  _widgetbook.WidgetbookFolder(
    name: 'Navigation',
    children: [
      _widgetbook.WidgetbookComponent(
        name: 'GlassNavigationBar',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Inline',
            builder: _glass_catalog_navigation.navBarInline,
          ),
          _widgetbook.WidgetbookUseCase(
            name: 'Large title',
            builder: _glass_catalog_navigation.navBarLargeTitle,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassNavigationSplitView',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Compact',
            builder: _glass_catalog_navigation.splitViewCompact,
          ),
          _widgetbook.WidgetbookUseCase(
            name: 'Wide split',
            builder: _glass_catalog_navigation.splitViewWide,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassSidebar',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Library sections',
            builder: _glass_catalog_navigation.sidebarLibrary,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassTabBar',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Minimized',
            builder: _glass_catalog_navigation.tabsMinimized,
          ),
          _widgetbook.WidgetbookUseCase(
            name: 'Search active',
            builder: _glass_catalog_navigation.tabsSearchActive,
          ),
          _widgetbook.WidgetbookUseCase(
            name: 'Tabs',
            builder: _glass_catalog_navigation.tabs,
          ),
          _widgetbook.WidgetbookUseCase(
            name: 'With accessory',
            builder: _glass_catalog_navigation.tabsWithAccessory,
          ),
          _widgetbook.WidgetbookUseCase(
            name: 'With badge',
            builder: _glass_catalog_navigation.tabsWithBadge,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassToolbar',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Action clusters',
            builder: _glass_catalog_navigation.toolbarClusters,
          ),
        ],
      ),
    ],
  ),
  _widgetbook.WidgetbookFolder(
    name: 'Presentations',
    children: [
      _widgetbook.WidgetbookComponent(
        name: 'GlassContextMenu',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Long press',
            builder: _glass_catalog_presentations.actions,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassDialog',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Confirmation',
            builder: _glass_catalog_presentations.dialog,
          ),
          _widgetbook.WidgetbookUseCase(
            name: 'Destructive action',
            builder: _glass_catalog_presentations.confirm,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassMenu',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Actions',
            builder: _glass_catalog_presentations.menu,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassMenuDivider',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Separator',
            builder: _glass_catalog_presentations.divider,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassMenuItem',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Action',
            builder: _glass_catalog_presentations.item,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassMenuSectionHeader',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Heading',
            builder: _glass_catalog_presentations.header,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassModalSheet',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Open sheet',
            builder: _glass_catalog_presentations.sheet,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassPopover',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Inspector',
            builder: _glass_catalog_presentations.popover,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'GlassPullDownButton',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Sort',
            builder: _glass_catalog_presentations.pullDown,
          ),
        ],
      ),
    ],
  ),
  _widgetbook.WidgetbookFolder(
    name: 'Reader',
    children: [
      _widgetbook.WidgetbookComponent(
        name: 'AdaptiveMangaReader',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'In memory',
            builder: _glass_catalog_reader.reader,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'LiquidGlassBookLeafScrubber',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Horizontal',
            builder: _glass_catalog_reader.scrub,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'LiquidGlassVerticalBookLeafRail',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Vertical',
            builder: _glass_catalog_reader.rail,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'MangaPageContextMenuHost',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Page actions',
            builder: _glass_catalog_reader.pageMenu,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'PageOverlaySlot',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Annotation',
            builder: _glass_catalog_reader.annotation,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'ReaderSettingsPopoverContent',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Preferences',
            builder: _glass_catalog_reader.settings,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'ReaderTitlePill',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Bookmark',
            builder: _glass_catalog_reader.title,
          ),
        ],
      ),
      _widgetbook.WidgetbookComponent(
        name: 'TabletopReaderDeck',
        useCases: [
          _widgetbook.WidgetbookUseCase(
            name: 'Chapters',
            builder: _glass_catalog_reader.deck,
          ),
        ],
      ),
    ],
  ),
];
