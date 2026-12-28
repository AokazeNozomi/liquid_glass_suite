import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) async {
  if (args.isEmpty || args.first == '--help' || args.first == '-h') {
    _printUsage();
    exit(args.isEmpty ? 64 : 0);
  }

  final command = args.first;
  var device = 'macos';
  String? filter;
  String? themes;
  var benchmark = false;
  var openReport = false;

  for (var i = 1; i < args.length; i++) {
    final arg = args[i];
    if (arg == '-d' && i + 1 < args.length) {
      device = args[++i];
    } else if (arg.startsWith('--device=')) {
      device = arg.substring('--device='.length);
    } else if (arg.startsWith('--filter=')) {
      filter = arg.substring('--filter='.length);
    } else if (arg.startsWith('--themes=')) {
      themes = arg.substring('--themes='.length);
    } else if (arg == '--benchmark') {
      benchmark = true;
    } else if (arg == '--open') {
      openReport = true;
    } else {
      stderr.writeln('Unknown argument: $arg');
      _printUsage();
      exit(64);
    }
  }

  final repoRoot = Directory.current.path;
  final baselineDir = Directory('$repoRoot/.visual_review/baseline');
  final latestDir = Directory('$repoRoot/.visual_review/latest');
  final reportFile = File('$repoRoot/.visual_review/report.html');

  switch (command) {
    case 'baseline':
      await _runCapture(
        repoRoot: repoRoot,
        outDir: baselineDir,
        device: device,
        filter: filter,
        themes: themes,
        benchmark: benchmark,
      );
    case 'capture':
      await _runCapture(
        repoRoot: repoRoot,
        outDir: latestDir,
        device: device,
        filter: filter,
        themes: themes,
        benchmark: benchmark,
      );
    case 'diff':
      await _buildReport(
        baselineDir: baselineDir,
        latestDir: latestDir,
        reportFile: reportFile,
        openReport: openReport,
      );
    case 'run':
      await _runCapture(
        repoRoot: repoRoot,
        outDir: latestDir,
        device: device,
        filter: filter,
        themes: themes,
        benchmark: benchmark,
      );
      await _buildReport(
        baselineDir: baselineDir,
        latestDir: latestDir,
        reportFile: reportFile,
        openReport: openReport,
      );
    default:
      stderr.writeln('Unknown command: $command');
      _printUsage();
      exit(64);
  }
}

void _printUsage() {
  stdout.writeln('''
Local native GPU visual review CLI for liquid_glass_suite.

Usage:
  dart run tools/visual_review.dart baseline [-d <device>] [--filter=<substr>] [--themes=Light,Dark] [--benchmark]
  dart run tools/visual_review.dart capture  [-d <device>] [--filter=<substr>] [--themes=Light,Dark] [--benchmark]
  dart run tools/visual_review.dart diff     [--open]
  dart run tools/visual_review.dart run      [-d <device>] [--filter=<substr>] [--themes=Light,Dark] [--benchmark] [--open]
''');
}

Future<void> _runCapture({
  required String repoRoot,
  required Directory outDir,
  required String device,
  String? filter,
  String? themes,
  bool benchmark = false,
}) async {
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  final driveArgs = [
    'drive',
    '--driver=test_driver/snapshot_driver.dart',
    '--target=integration_test/capture_snapshots_test.dart',
    '-d',
    device,
    if (filter != null && filter.isNotEmpty) '--dart-define=FILTER=$filter',
    if (themes != null && themes.isNotEmpty) '--dart-define=THEMES=$themes',
    if (benchmark) '--dart-define=BENCHMARK=true',
  ];

  stdout.writeln('Running: flutter ${driveArgs.join(' ')}');
  stdout.writeln('Output:  ${outDir.path}');

  final process = await Process.start(
    'flutter',
    driveArgs,
    workingDirectory: '$repoRoot/apps/widgetbook',
    environment: {'SNAPSHOT_OUT_DIR': outDir.path},
    mode: ProcessStartMode.inheritStdio,
  );
  final exitCode = await process.exitCode;
  if (exitCode != 0) {
    exit(exitCode);
  }
}

Future<void> _buildReport({
  required Directory baselineDir,
  required Directory latestDir,
  required File reportFile,
  required bool openReport,
}) async {
  final baselineManifest = _readManifest(baselineDir);
  final latestManifest = _readManifest(latestDir);

  final baselineFiles = _listPngs(baselineDir);
  final latestFiles = _listPngs(latestDir);
  final allStems = {...baselineFiles.keys, ...latestFiles.keys}.toList()
    ..sort();

  final scenarioMeta = <String, Map<String, String>>{};
  for (final manifest in [baselineManifest, latestManifest]) {
    final list = manifest['scenarios'];
    if (list is List) {
      for (final item in list) {
        if (item is Map) {
          final stem = item['stem']?.toString();
          if (stem != null) {
            scenarioMeta[stem] = {
              'path': item['path']?.toString() ?? stem,
              'theme': item['theme']?.toString() ?? _inferTheme(stem),
            };
          }
        }
      }
    }
  }

  final entries = <Map<String, Object?>>[];
  for (final stem in allStems) {
    final bFile = baselineFiles[stem];
    final lFile = latestFiles[stem];
    final bBytes = bFile?.readAsBytesSync();
    final lBytes = lFile?.readAsBytesSync();

    String status;
    if (bBytes == null) {
      status = 'added';
    } else if (lBytes == null) {
      status = 'removed';
    } else if (_bytesEqual(bBytes, lBytes)) {
      status = 'identical';
    } else {
      status = 'changed';
    }

    final meta = scenarioMeta[stem];
    entries.add({
      'stem': stem,
      'path': meta?['path'] ?? stem.replaceAll('__', '/'),
      'theme': meta?['theme'] ?? _inferTheme(stem),
      'status': status,
      'baseline': bBytes != null
          ? 'data:image/png;base64,${base64Encode(bBytes)}'
          : null,
      'latest': lBytes != null
          ? 'data:image/png;base64,${base64Encode(lBytes)}'
          : null,
    });
  }

  final payload = {
    'baseline': _summaryManifest(baselineManifest),
    'latest': _summaryManifest(latestManifest),
    'entries': entries,
  };

  reportFile.parent.createSync(recursive: true);
  reportFile.writeAsStringSync(_renderHtml(jsonEncode(payload)));

  final changed = entries.where((e) => e['status'] == 'changed').length;
  final added = entries.where((e) => e['status'] == 'added').length;
  final removed = entries.where((e) => e['status'] == 'removed').length;
  stdout.writeln(
    'Wrote ${reportFile.path} '
    '(${entries.length} scenarios: $changed changed, $added added, $removed removed)',
  );

  if (openReport) {
    if (Platform.isMacOS) {
      await Process.run('open', [reportFile.path]);
    } else if (Platform.isLinux) {
      await Process.run('xdg-open', [reportFile.path]);
    } else if (Platform.isWindows) {
      await Process.run('cmd', ['/c', 'start', '', reportFile.path]);
    }
  }
}

Map<String, Object?> _readManifest(Directory dir) {
  final file = File('${dir.path}/manifest.json');
  if (!file.existsSync()) return const {};
  try {
    final decoded = jsonDecode(file.readAsStringSync());
    if (decoded is Map) {
      return Map<String, Object?>.from(decoded);
    }
  } catch (_) {}
  return const {};
}

Map<String, Object?> _summaryManifest(Map<String, Object?> manifest) => {
  'renderer': manifest['renderer'] ?? 'missing',
  'platform': manifest['platform'] ?? 'unknown',
  'branch': manifest['branch'] ?? 'unknown',
  'commit': manifest['commit'] ?? 'unknown',
  'timestamp': manifest['timestamp'] ?? '',
};

Map<String, File> _listPngs(Directory dir) {
  if (!dir.existsSync()) return const {};
  final result = <String, File>{};
  for (final entity in dir.listSync()) {
    if (entity is File && entity.path.endsWith('.png')) {
      final name = entity.uri.pathSegments.last;
      result[name.substring(0, name.length - 4)] = entity;
    }
  }
  return result;
}

bool _bytesEqual(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

String _inferTheme(String stem) {
  if (stem.endsWith('__dark')) return 'Dark';
  if (stem.endsWith('__light')) return 'Light';
  return 'Unknown';
}

String _renderHtml(String safeJsonPayload) =>
    '''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width,initial-scale=1" />
<title>liquid_glass_suite — Local Visual Review</title>
<style>
  :root { color-scheme: dark; --bg: #0f1116; --panel: #171b23; --border: #2a3140; --text: #eef1f6; --muted: #98a2b3; --accent: #3b82f6; --warn: #f59e0b; --good: #10b981; --bad: #ef4444; }
  * { box-sizing: border-box; }
  body { margin: 0; font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif; background: var(--bg); color: var(--text); height: 100vh; display: grid; grid-template-rows: auto 1fr; overflow: hidden; }
  header { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; justify-content: space-between; padding: 10px 16px; background: var(--panel); border-bottom: 1px solid var(--border); font-size: 12px; }
  .meta { color: var(--muted); display: flex; gap: 14px; flex-wrap: wrap; }
  .meta b { color: var(--text); font-weight: 600; }
  main { display: grid; grid-template-columns: 320px 1fr; min-height: 0; }
  aside { border-right: 1px solid var(--border); background: var(--panel); display: flex; flex-direction: column; min-height: 0; }
  .filters { padding: 10px; border-bottom: 1px solid var(--border); display: grid; gap: 8px; }
  input[type="search"] { width: 100%; padding: 7px 10px; border-radius: 8px; border: 1px solid var(--border); background: var(--bg); color: var(--text); }
  .chips { display: flex; flex-wrap: wrap; gap: 5px; }
  button { cursor: pointer; background: var(--bg); color: var(--text); border: 1px solid var(--border); border-radius: 7px; padding: 4px 8px; font-size: 11.5px; }
  button.active { background: var(--accent); border-color: var(--accent); color: #fff; }
  #list { overflow-y: auto; flex: 1; padding: 6px; display: flex; flex-direction: column; gap: 3px; }
  .item { padding: 7px 9px; border-radius: 7px; display: flex; align-items: center; justify-content: space-between; gap: 8px; font-size: 12px; cursor: pointer; border: 1px solid transparent; }
  .item:hover { background: rgba(255,255,255,0.04); }
  .item.selected { background: rgba(59,130,246,0.18); border-color: rgba(59,130,246,0.5); }
  .item.viewed .name { opacity: 0.55; }
  .badge { font-size: 10px; padding: 1px 6px; border-radius: 999px; text-transform: uppercase; letter-spacing: 0.03em; }
  .badge.changed { background: rgba(245,158,11,0.2); color: #fcd34d; }
  .badge.added { background: rgba(16,185,129,0.2); color: #6ee7b7; }
  .badge.removed { background: rgba(239,68,68,0.2); color: #fca5a5; }
  .badge.identical { background: rgba(152,162,179,0.16); color: var(--muted); }
  section { display: flex; flex-direction: column; min-height: 0; overflow: hidden; }
  .toolbar { padding: 10px 14px; border-bottom: 1px solid var(--border); display: flex; flex-wrap: wrap; gap: 10px; align-items: center; justify-content: space-between; font-size: 12px; }
  .stage { flex: 1; overflow: auto; padding: 18px; display: flex; align-items: flex-start; justify-content: center; gap: 16px; }
  .pane { display: flex; flex-direction: column; align-items: center; gap: 6px; }
  .pane label { font-size: 11px; color: var(--muted); }
  img.preview, canvas.preview { max-width: 100%; border: 1px solid var(--border); border-radius: 10px; background: #000; }
  .split-wrap { position: relative; display: inline-block; border: 1px solid var(--border); border-radius: 10px; overflow: hidden; }
  .split-wrap img { display: block; max-width: 72vw; height: auto; }
  .split-top { position: absolute; inset: 0; overflow: hidden; }
  .overlay-top { position: absolute; inset: 0; }
  .metrics { color: var(--muted); font-variant-numeric: tabular-nums; }
  .metrics b { color: var(--text); }
</style>
</head>
<body>
<header>
  <div><strong>liquid_glass_suite</strong> · Local Visual Review</div>
  <div class="meta" id="meta"></div>
</header>
<main>
  <aside>
    <div class="filters">
      <input id="search" type="search" placeholder="Search scenarios..." />
      <div class="chips" id="chips"></div>
    </div>
    <div id="list"></div>
  </aside>
  <section>
    <div class="toolbar">
      <div class="chips" id="modes"></div>
      <div id="sliderBox"></div>
      <div class="metrics" id="metrics"></div>
      <button id="viewedBtn">Mark viewed (v)</button>
    </div>
    <div class="stage" id="stage"></div>
  </section>
</main>
<script>
const DATA = $safeJsonPayload;
const MODES = ['side-by-side', 'split', 'overlay', 'diff'];
const FILTERS = ['all', 'changed', 'added', 'removed', 'Light', 'Dark'];
let activeFilter = 'all';
let activeMode = 'side-by-side';
let splitPct = 50;
let overlayAlpha = 50;
let selectedStem = null;
const viewedKey = 'lg_visual_review_viewed_v1';
const viewed = new Set(JSON.parse(localStorage.getItem(viewedKey) || '[]'));

document.getElementById('meta').innerHTML =
  '<span>Baseline: <b>' + esc(DATA.baseline.renderer) + '</b> (' + esc(DATA.baseline.branch) + '@' + esc(DATA.baseline.commit) + ')</span>' +
  '<span>Latest: <b>' + esc(DATA.latest.renderer) + '</b> (' + esc(DATA.latest.branch) + '@' + esc(DATA.latest.commit) + ')</span>' +
  '<span>Keys: <b>j/k</b> nav · <b>d</b> mode · <b>v</b> viewed</span>';

function esc(s) { return String(s || '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c])); }
function filtered() {
  const q = document.getElementById('search').value.trim().toLowerCase();
  return DATA.entries.filter(e => {
    if (activeFilter === 'Light' || activeFilter === 'Dark') { if (e.theme !== activeFilter) return false; }
    else if (activeFilter !== 'all' && e.status !== activeFilter) return false;
    return !q || e.path.toLowerCase().includes(q) || e.stem.toLowerCase().includes(q);
  });
}

function renderChips() {
  document.getElementById('chips').innerHTML = FILTERS.map(f =>
    '<button class="' + (f === activeFilter ? 'active' : '') + '" data-f="' + f + '">' + f + '</button>'
  ).join('');
  document.querySelectorAll('#chips button').forEach(b => b.onclick = () => { activeFilter = b.dataset.f; render(); });
  document.getElementById('modes').innerHTML = MODES.map(m =>
    '<button class="' + (m === activeMode ? 'active' : '') + '" data-m="' + m + '">' + m + '</button>'
  ).join('');
  document.querySelectorAll('#modes button').forEach(b => b.onclick = () => { activeMode = b.dataset.m; renderStage(); renderChips(); });
}

function renderList(items) {
  if (!items.some(e => e.stem === selectedStem)) selectedStem = items[0]?.stem || null;
  document.getElementById('list').innerHTML = items.map(e =>
    '<div class="item ' + (e.stem === selectedStem ? 'selected ' : '') + (viewed.has(e.stem) ? 'viewed' : '') + '" data-s="' + esc(e.stem) + '">' +
      '<span class="name">' + esc(e.path) + ' · ' + esc(e.theme) + '</span>' +
      '<span class="badge ' + e.status + '">' + e.status + '</span>' +
    '</div>'
  ).join('');
  document.querySelectorAll('.item').forEach(el => el.onclick = () => { selectedStem = el.dataset.s; render(); });
}

function loadImg(src) {
  return new Promise((res, rej) => { const i = new Image(); i.onload = () => res(i); i.onerror = rej; i.src = src; });
}

async function computeDiff(entry) {
  if (!entry.baseline || !entry.latest) return null;
  const [bImg, lImg] = await Promise.all([loadImg(entry.baseline), loadImg(entry.latest)]);
  const w = Math.max(bImg.width, lImg.width), h = Math.max(bImg.height, lImg.height);
  const bc = document.createElement('canvas'); bc.width = w; bc.height = h;
  const lc = document.createElement('canvas'); lc.width = w; lc.height = h;
  const dc = document.createElement('canvas'); dc.width = w; dc.height = h;
  const bctx = bc.getContext('2d'), lctx = lc.getContext('2d'), dctx = dc.getContext('2d');
  bctx.drawImage(bImg, 0, 0); lctx.drawImage(lImg, 0, 0);
  const bd = bctx.getImageData(0, 0, w, h).data, ld = lctx.getImageData(0, 0, w, h).data;
  const out = dctx.createImageData(w, h);
  let changed = 0, maxDelta = 0;
  for (let i = 0; i < bd.length; i += 4) {
    const dr = Math.abs(bd[i] - ld[i]), dg = Math.abs(bd[i+1] - ld[i+1]), db = Math.abs(bd[i+2] - ld[i+2]), da = Math.abs(bd[i+3] - ld[i+3]);
    const mx = Math.max(dr, dg, db, da);
    if (mx > maxDelta) maxDelta = mx;
    if (mx > 0) {
      changed++;
      out.data[i] = 255; out.data[i+1] = Math.max(0, 80 - mx); out.data[i+2] = 60; out.data[i+3] = 255;
    } else {
      const lum = Math.round(ld[i]*0.299 + ld[i+1]*0.587 + ld[i+2]*0.114);
      out.data[i] = out.data[i+1] = out.data[i+2] = Math.round(lum * 0.25); out.data[i+3] = 255;
    }
  }
  dctx.putImageData(out, 0, 0);
  return { canvas: dc, pct: ((changed / (w * h)) * 100).toFixed(3), maxDelta, changed, total: w * h };
}

async function renderStage() {
  const stage = document.getElementById('stage');
  const metrics = document.getElementById('metrics');
  const sliderBox = document.getElementById('sliderBox');
  const entry = DATA.entries.find(e => e.stem === selectedStem);
  if (!entry) { stage.innerHTML = '<div class="meta">No matching scenarios.</div>'; metrics.innerHTML = ''; sliderBox.innerHTML = ''; return; }
  document.getElementById('viewedBtn').textContent = viewed.has(entry.stem) ? 'Unmark viewed (v)' : 'Mark viewed (v)';
  sliderBox.innerHTML = '';
  metrics.innerHTML = 'Status: <b>' + entry.status + '</b>';

  if (activeMode === 'side-by-side') {
    stage.innerHTML =
      '<div class="pane"><label>Baseline</label>' + (entry.baseline ? '<img class="preview" src="' + entry.baseline + '" />' : '<span class="meta">Missing</span>') + '</div>' +
      '<div class="pane"><label>Latest</label>' + (entry.latest ? '<img class="preview" src="' + entry.latest + '" />' : '<span class="meta">Missing</span>') + '</div>';
  } else if (activeMode === 'split' && entry.baseline && entry.latest) {
    sliderBox.innerHTML = '<label>Split <input id="splitRange" type="range" min="0" max="100" value="' + splitPct + '" /></label>';
    stage.innerHTML = '<div class="split-wrap"><img src="' + entry.baseline + '" /><div class="split-top" id="splitTop" style="clip-path: inset(0 ' + (100 - splitPct) + '% 0 0);"><img src="' + entry.latest + '" /></div></div>';
    document.getElementById('splitRange').oninput = e => { splitPct = Number(e.target.value); document.getElementById('splitTop').style.clipPath = 'inset(0 ' + (100 - splitPct) + '% 0 0)'; };
  } else if (activeMode === 'overlay' && entry.baseline && entry.latest) {
    sliderBox.innerHTML = '<label>Opacity <input id="ovRange" type="range" min="0" max="100" value="' + overlayAlpha + '" /></label>';
    stage.innerHTML = '<div class="split-wrap"><img src="' + entry.baseline + '" /><img class="overlay-top" id="ovTop" style="opacity:' + (overlayAlpha/100) + ';" src="' + entry.latest + '" /></div>';
    document.getElementById('ovRange').oninput = e => { overlayAlpha = Number(e.target.value); document.getElementById('ovTop').style.opacity = overlayAlpha / 100; };
  } else if (activeMode === 'diff' && entry.baseline && entry.latest) {
    const diff = await computeDiff(entry);
    stage.innerHTML = '';
    if (diff) {
      diff.canvas.className = 'preview';
      stage.appendChild(diff.canvas);
      metrics.innerHTML = 'Changed: <b>' + diff.pct + '%</b> (' + diff.changed + '/' + diff.total + ') · max Δ: <b>' + diff.maxDelta + '</b>';
    }
  } else {
    stage.innerHTML = '<div class="pane">' + (entry.latest ? '<img class="preview" src="' + entry.latest + '" />' : (entry.baseline ? '<img class="preview" src="' + entry.baseline + '" />' : 'No image')) + '</div>';
  }
  if (activeMode !== 'diff' && entry.baseline && entry.latest && entry.status === 'changed') {
    const diff = await computeDiff(entry);
    if (diff && selectedStem === entry.stem) metrics.innerHTML = 'Changed: <b>' + diff.pct + '%</b> · max Δ: <b>' + diff.maxDelta + '</b>';
  }
}

function render() { const items = filtered(); renderChips(); renderList(items); renderStage(); }
document.getElementById('search').oninput = render;
document.getElementById('viewedBtn').onclick = () => {
  if (!selectedStem) return;
  if (viewed.has(selectedStem)) viewed.delete(selectedStem); else viewed.add(selectedStem);
  localStorage.setItem(viewedKey, JSON.stringify([...viewed]));
  render();
};
window.addEventListener('keydown', e => {
  if (e.target.tagName === 'INPUT') return;
  const items = filtered();
  const idx = items.findIndex(x => x.stem === selectedStem);
  if (e.key === 'j' && idx < items.length - 1) { selectedStem = items[idx + 1].stem; render(); }
  else if (e.key === 'k' && idx > 0) { selectedStem = items[idx - 1].stem; render(); }
  else if (e.key === 'd') { activeMode = MODES[(MODES.indexOf(activeMode) + 1) % MODES.length]; renderChips(); renderStage(); }
  else if (e.key === 'v') { document.getElementById('viewedBtn').click(); }
});
render();
</script>
</body>
</html>
''';
