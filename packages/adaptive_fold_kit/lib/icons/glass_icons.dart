import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';

typedef _GlyphDraw = void Function(Canvas canvas, Size size, Color color);

/// SF-Symbol-compatible icon set combining `CupertinoIcons` for standard
/// system symbols with compact [CustomPainter] paths for specialized glyphs.
class GlassIcon extends StatelessWidget {
  const GlassIcon._({
    super.key,
    this.iconData,
    _GlyphDraw? draw,
    this.size = 18,
    this.color,
    this.semanticLabel,
    this.mutedDefault = false,
  }) : _draw = draw,
       assert(iconData != null || draw != null);

  final IconData? iconData;
  final _GlyphDraw? _draw;
  final double size;
  final Color? color;
  final String? semanticLabel;
  final bool mutedDefault;

  /// Apple `sidebar.left`
  factory GlassIcon.sidebarLeft({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.sidebar_left,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Horizontal key (`key.horizontal`)
  factory GlassIcon.newKey({
    Key? key,
    double size = 19,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    draw: _drawNewKey,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// `photo.on.rectangle.angled` (Import Media / Files)
  factory GlassIcon.photoLibrary({
    Key? key,
    double size = 19,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    draw: _drawPhotoLibrary,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Camera (`camera`)
  factory GlassIcon.camera({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.camera,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Notched `gearshape` (Settings)
  factory GlassIcon.gear({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.gear_alt,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Solid filled padlock (`lock.fill`)
  factory GlassIcon.solidLock({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.lock_fill,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Closed outline padlock (`lock`)
  factory GlassIcon.lockClosed({
    Key? key,
    double size = 15,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.lock,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
    mutedDefault: true,
  );

  /// Open outline padlock (`lock.open`)
  factory GlassIcon.lockOpen({
    Key? key,
    double size = 15,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.lock_open,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// 3-line filter/sort icon (`line.3.horizontal.decrease`)
  factory GlassIcon.filterSort({
    Key? key,
    double size = 17,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.line_horizontal_3_decrease,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Magnifying glass (`magnifyingglass`)
  factory GlassIcon.search({
    Key? key,
    double size = 17,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.search,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// 3-dot horizontal ellipsis (`ellipsis`)
  factory GlassIcon.ellipsis({
    Key? key,
    double size = 17,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.ellipsis,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Face ID frame (`faceid`)
  factory GlassIcon.faceId({
    Key? key,
    double size = 22,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    draw: _drawFaceId,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Minimal close cross (`xmark`)
  factory GlassIcon.close({
    Key? key,
    double size = 15,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.xmark,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Confirmation checkmark (`checkmark`)
  factory GlassIcon.checkmark({
    Key? key,
    double size = 16,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.checkmark,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Outline folder (`folder`)
  factory GlassIcon.folder({
    Key? key,
    double size = 16,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.folder,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Outline iCloud glyph (`icloud`)
  factory GlassIcon.cloud({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.cloud,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Outline device glyph (`ipad.landscape`)
  factory GlassIcon.device({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.desktopcomputer,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// `chevron.left`
  factory GlassIcon.chevronLeft({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.chevron_left,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// `book.pages` (Double-page spread)
  factory GlassIcon.doublePage({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    draw: _drawDoublePage,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// `slider.horizontal.3`
  factory GlassIcon.sliders({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.slider_horizontal_3,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// `square.and.arrow.up`
  factory GlassIcon.share({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.share,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// `trash`
  factory GlassIcon.trash({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.trash,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// `captions.bubble` / `captions.bubble.fill`
  factory GlassIcon.captions({
    Key? key,
    double size = 19,
    Color? color,
    String? semanticLabel,
    bool filled = false,
  }) => GlassIcon._(
    draw: filled ? _drawCaptionsFilled : _drawCaptionsOutline,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// `waveform`
  factory GlassIcon.waveform({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.waveform,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// `translate`
  factory GlassIcon.translate({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    draw: _drawTranslate,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// `text.viewfinder` (Live Text OCR)
  factory GlassIcon.liveText({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    draw: _drawLiveText,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// `bookmark` / `bookmark.fill`
  factory GlassIcon.bookmark({
    Key? key,
    double size = 18,
    bool filled = false,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: filled ? CupertinoIcons.bookmark_fill : CupertinoIcons.bookmark,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// `lasso` (Subject Lift / Sticker Cutout)
  factory GlassIcon.lasso({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    draw: _drawLasso,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Chapter list (`list.bullet`)
  factory GlassIcon.chapters({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.list_bullet,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Bookshelf library (`books.vertical`)
  factory GlassIcon.library({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.book,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Generic document / archive (`doc.text`)
  factory GlassIcon.document({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    iconData: CupertinoIcons.doc_text,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Biometric fingerprint ridges (Touch ID / Android Biometrics / Linux fprintd)
  factory GlassIcon.fingerprint({
    Key? key,
    double size = 22,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    draw: _drawFingerprint,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Windows Hello scanner emblem
  factory GlassIcon.windowsHello({
    Key? key,
    double size = 22,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    draw: _drawWindowsHello,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  /// Synced folder glyph (Syncthing / OneDrive / Nextcloud / iCloud Drive)
  factory GlassIcon.folderSync({
    Key? key,
    double size = 18,
    Color? color,
    String? semanticLabel,
  }) => GlassIcon._(
    draw: _drawFolderSync,
    key: key,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
  );

  @override
  Widget build(BuildContext context) {
    final colors = GlassTheme.colorsOf(context);
    final resolvedColor =
        color ??
        (mutedDefault
            ? colors.labelSecondary
            : (IconTheme.of(context).color ?? colors.labelPrimary));

    final Widget glyph = iconData != null
        ? Icon(iconData!, size: size, color: resolvedColor)
        : SizedBox(
            width: size,
            height: size,
            child: CustomPaint(painter: _GlyphPainter(resolvedColor, _draw!)),
          );
    if (semanticLabel != null) {
      return Semantics(label: semanticLabel, image: true, child: glyph);
    }
    return ExcludeSemantics(child: glyph);
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.color, this.draw);

  final Color color;
  final _GlyphDraw draw;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size, color);

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.color != color || old.draw != draw;
}

Paint _strokePaint(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void _drawNewKey(Canvas canvas, Size size, Color color) {
  final s = size.width / 24.0;
  final p = _strokePaint(color, 1.95 * s);
  canvas.drawCircle(Offset(8.0 * s, 12.0 * s), 4.0 * s, p);
  canvas.drawLine(Offset(12.0 * s, 12.0 * s), Offset(20.5 * s, 12.0 * s), p);
  canvas.drawLine(Offset(17.0 * s, 12.0 * s), Offset(17.0 * s, 15.2 * s), p);
  canvas.drawLine(Offset(20.0 * s, 12.0 * s), Offset(20.0 * s, 14.6 * s), p);
}

void _drawPhotoLibrary(Canvas canvas, Size size, Color color) {
  final s = size.width / 24.0;
  final p = _strokePaint(color, 1.85 * s);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(6.2 * s, 7.2 * s, 14.0 * s, 12.0 * s),
      Radius.circular(2.2 * s),
    ),
    p,
  );
  final back = Path()
    ..moveTo(4.7 * s, 15.5 * s)
    ..lineTo(3.6 * s, 9.1 * s)
    ..quadraticBezierTo(3.4 * s, 7.2 * s, 5.2 * s, 6.8 * s)
    ..lineTo(14.5 * s, 5.1 * s)
    ..quadraticBezierTo(16.2 * s, 4.8 * s, 16.8 * s, 6.1 * s);
  canvas.drawPath(back, p);
  final ridge = Path()
    ..moveTo(9.0 * s, 16.2 * s)
    ..lineTo(12.0 * s, 13.0 * s)
    ..lineTo(14.5 * s, 15.2 * s)
    ..lineTo(16.6 * s, 13.4 * s)
    ..lineTo(18.2 * s, 15.2 * s);
  canvas.drawPath(ridge, p);
}

void _drawFaceId(Canvas canvas, Size size, Color color) {
  final s = size.width / 24.0;
  final p = _strokePaint(color, 1.65 * s);
  final tl = Path()
    ..moveTo(3.2 * s, 7.6 * s)
    ..lineTo(3.2 * s, 6.2 * s)
    ..quadraticBezierTo(3.2 * s, 3.2 * s, 6.2 * s, 3.2 * s)
    ..lineTo(7.6 * s, 3.2 * s);
  final tr = Path()
    ..moveTo(16.4 * s, 3.2 * s)
    ..lineTo(17.8 * s, 3.2 * s)
    ..quadraticBezierTo(20.8 * s, 3.2 * s, 20.8 * s, 6.2 * s)
    ..lineTo(20.8 * s, 7.6 * s);
  final bl = Path()
    ..moveTo(3.2 * s, 16.4 * s)
    ..lineTo(3.2 * s, 17.8 * s)
    ..quadraticBezierTo(3.2 * s, 20.8 * s, 6.2 * s, 20.8 * s)
    ..lineTo(7.6 * s, 20.8 * s);
  final br = Path()
    ..moveTo(16.4 * s, 20.8 * s)
    ..lineTo(17.8 * s, 20.8 * s)
    ..quadraticBezierTo(20.8 * s, 20.8 * s, 20.8 * s, 17.8 * s)
    ..lineTo(20.8 * s, 16.4 * s);
  canvas.drawPath(tl, p);
  canvas.drawPath(tr, p);
  canvas.drawPath(bl, p);
  canvas.drawPath(br, p);
  canvas.drawLine(Offset(8.6 * s, 8.8 * s), Offset(8.6 * s, 10.2 * s), p);
  canvas.drawLine(Offset(15.4 * s, 8.8 * s), Offset(15.4 * s, 10.2 * s), p);
  final nose = Path()
    ..moveTo(12.2 * s, 8.6 * s)
    ..lineTo(12.2 * s, 12.6 * s)
    ..quadraticBezierTo(12.2 * s, 13.4 * s, 11.3 * s, 13.4 * s);
  canvas.drawPath(nose, p);
  final smile = Path()
    ..moveTo(8.9 * s, 15.6 * s)
    ..quadraticBezierTo(12.0 * s, 17.5 * s, 15.1 * s, 15.6 * s);
  canvas.drawPath(smile, p);
}

void _drawDoublePage(Canvas canvas, Size size, Color color) {
  final s = size.width / 24.0;
  final p = _strokePaint(color, 1.75 * s);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(2.6 * s, 4.6 * s, 18.8 * s, 14.8 * s),
      Radius.circular(2.6 * s),
    ),
    p,
  );
  canvas.drawLine(Offset(12.0 * s, 4.6 * s), Offset(12.0 * s, 19.4 * s), p);
}

void _drawCaptions(Canvas canvas, Size size, Color color, bool filled) {
  final s = size.width / 24.0;
  final stroke = _strokePaint(color, 1.75 * s);
  final bubble = Path()
    ..moveTo(5.8 * s, 4.4 * s)
    ..lineTo(18.2 * s, 4.4 * s)
    ..quadraticBezierTo(20.8 * s, 4.4 * s, 20.8 * s, 7.0 * s)
    ..lineTo(20.8 * s, 14.4 * s)
    ..quadraticBezierTo(20.8 * s, 17.0 * s, 18.2 * s, 17.0 * s)
    ..lineTo(10.8 * s, 17.0 * s)
    ..lineTo(6.4 * s, 20.0 * s)
    ..quadraticBezierTo(5.8 * s, 20.4 * s, 5.8 * s, 19.6 * s)
    ..lineTo(5.8 * s, 17.0 * s)
    ..quadraticBezierTo(3.2 * s, 17.0 * s, 3.2 * s, 14.4 * s)
    ..lineTo(3.2 * s, 7.0 * s)
    ..quadraticBezierTo(3.2 * s, 4.4 * s, 5.8 * s, 4.4 * s)
    ..close();
  if (filled) {
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawPath(
      bubble,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
    final cutout = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(7.0 * s, 9.2 * s),
      Offset(11.0 * s, 9.2 * s),
      cutout,
    );
    canvas.drawLine(
      Offset(13.6 * s, 9.2 * s),
      Offset(17.0 * s, 9.2 * s),
      cutout,
    );
    canvas.drawLine(
      Offset(7.0 * s, 12.6 * s),
      Offset(9.2 * s, 12.6 * s),
      cutout,
    );
    canvas.drawLine(
      Offset(11.8 * s, 12.6 * s),
      Offset(17.0 * s, 12.6 * s),
      cutout,
    );
    canvas.restore();
  } else {
    canvas.drawPath(bubble, stroke);
    final linePaint = _strokePaint(color, 1.65 * s);
    canvas.drawLine(
      Offset(7.0 * s, 9.2 * s),
      Offset(10.8 * s, 9.2 * s),
      linePaint,
    );
    canvas.drawLine(
      Offset(13.4 * s, 9.2 * s),
      Offset(17.0 * s, 9.2 * s),
      linePaint,
    );
    canvas.drawLine(
      Offset(7.0 * s, 12.6 * s),
      Offset(9.0 * s, 12.6 * s),
      linePaint,
    );
    canvas.drawLine(
      Offset(11.6 * s, 12.6 * s),
      Offset(17.0 * s, 12.6 * s),
      linePaint,
    );
  }
}

void _drawCaptionsOutline(Canvas canvas, Size size, Color color) =>
    _drawCaptions(canvas, size, color, false);

void _drawCaptionsFilled(Canvas canvas, Size size, Color color) =>
    _drawCaptions(canvas, size, color, true);

void _drawTranslate(Canvas canvas, Size size, Color color) {
  final s = size.width / 24.0;
  final p = _strokePaint(color, 1.7 * s);
  canvas.drawLine(Offset(7.6 * s, 3.6 * s), Offset(7.6 * s, 5.6 * s), p);
  canvas.drawLine(Offset(3.2 * s, 5.8 * s), Offset(12.2 * s, 5.8 * s), p);
  final leftArc = Path()
    ..moveTo(10.6 * s, 5.8 * s)
    ..quadraticBezierTo(9.4 * s, 11.2 * s, 4.0 * s, 13.8 * s);
  canvas.drawPath(leftArc, p);
  final rightLeg = Path()
    ..moveTo(5.6 * s, 7.8 * s)
    ..quadraticBezierTo(7.8 * s, 11.2 * s, 11.4 * s, 13.2 * s);
  canvas.drawPath(rightLeg, p);
  final letterA = Path()
    ..moveTo(12.6 * s, 20.2 * s)
    ..lineTo(16.4 * s, 10.6 * s)
    ..lineTo(20.2 * s, 20.2 * s);
  canvas.drawPath(letterA, p);
  canvas.drawLine(Offset(14.0 * s, 17.2 * s), Offset(18.8 * s, 17.2 * s), p);
}

void _drawLiveText(Canvas canvas, Size size, Color color) {
  final s = size.width / 24.0;
  final p = _strokePaint(color, 1.7 * s);
  final tl = Path()
    ..moveTo(3.4 * s, 8.2 * s)
    ..lineTo(3.4 * s, 6.2 * s)
    ..quadraticBezierTo(3.4 * s, 3.4 * s, 6.2 * s, 3.4 * s)
    ..lineTo(8.2 * s, 3.4 * s);
  final tr = Path()
    ..moveTo(15.8 * s, 3.4 * s)
    ..lineTo(17.8 * s, 3.4 * s)
    ..quadraticBezierTo(20.6 * s, 3.4 * s, 20.6 * s, 6.2 * s)
    ..lineTo(20.6 * s, 8.2 * s);
  final bl = Path()
    ..moveTo(3.4 * s, 15.8 * s)
    ..lineTo(3.4 * s, 17.8 * s)
    ..quadraticBezierTo(3.4 * s, 20.6 * s, 6.2 * s, 20.6 * s)
    ..lineTo(8.2 * s, 20.6 * s);
  final br = Path()
    ..moveTo(15.8 * s, 20.6 * s)
    ..lineTo(17.8 * s, 20.6 * s)
    ..quadraticBezierTo(20.6 * s, 20.6 * s, 20.6 * s, 17.8 * s)
    ..lineTo(20.6 * s, 15.8 * s);
  canvas.drawPath(tl, p);
  canvas.drawPath(tr, p);
  canvas.drawPath(bl, p);
  canvas.drawPath(br, p);
  final lp = _strokePaint(color, 1.65 * s);
  canvas.drawLine(Offset(7.2 * s, 8.8 * s), Offset(16.8 * s, 8.8 * s), lp);
  canvas.drawLine(Offset(7.2 * s, 12.0 * s), Offset(16.8 * s, 12.0 * s), lp);
  canvas.drawLine(Offset(7.2 * s, 15.2 * s), Offset(13.2 * s, 15.2 * s), lp);
}

void _drawLasso(Canvas canvas, Size size, Color color) {
  final s = size.width / 24.0;
  final p = _strokePaint(color, 1.75 * s);
  canvas.save();
  canvas.translate(12.2 * s, 9.6 * s);
  canvas.rotate(-0.24);
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: 16.4 * s, height: 10.6 * s),
    p,
  );
  canvas.restore();
  canvas.drawCircle(Offset(7.6 * s, 14.6 * s), 2.1 * s, p);
  final tail = Path()
    ..moveTo(7.4 * s, 16.7 * s)
    ..cubicTo(7.2 * s, 20.0 * s, 10.6 * s, 21.2 * s, 13.8 * s, 19.8 * s);
  canvas.drawPath(tail, p);
}

void _drawFingerprint(Canvas canvas, Size size, Color color) {
  final s = size.width / 24.0;
  final p = _strokePaint(color, 1.55 * s);
  canvas.drawArc(
    Rect.fromCenter(
      center: Offset(12.0 * s, 12.6 * s),
      width: 14.8 * s,
      height: 16.4 * s,
    ),
    -math.pi * 0.88,
    math.pi * 0.76,
    false,
    p,
  );
  canvas.drawArc(
    Rect.fromCenter(
      center: Offset(12.0 * s, 12.8 * s),
      width: 10.6 * s,
      height: 12.2 * s,
    ),
    -math.pi * 0.92,
    math.pi * 1.12,
    false,
    p,
  );
  canvas.drawArc(
    Rect.fromCenter(
      center: Offset(12.0 * s, 13.0 * s),
      width: 6.4 * s,
      height: 7.8 * s,
    ),
    -math.pi * 0.95,
    math.pi * 1.35,
    false,
    p,
  );
  final center = Path()
    ..moveTo(12.0 * s, 11.4 * s)
    ..quadraticBezierTo(12.0 * s, 15.6 * s, 10.0 * s, 18.8 * s);
  canvas.drawPath(center, p);
  final lower = Path()
    ..moveTo(7.4 * s, 14.8 * s)
    ..quadraticBezierTo(7.8 * s, 17.6 * s, 6.4 * s, 19.4 * s);
  canvas.drawPath(lower, p);
  final lowerR = Path()
    ..moveTo(16.2 * s, 14.4 * s)
    ..quadraticBezierTo(15.8 * s, 17.4 * s, 13.8 * s, 19.6 * s);
  canvas.drawPath(lowerR, p);
}

void _drawWindowsHello(Canvas canvas, Size size, Color color) {
  final s = size.width / 24.0;
  final p = _strokePaint(color, 1.65 * s);
  canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.6 * s, p);
  final fill = Paint()..color = color;
  canvas.drawCircle(Offset(9.1 * s, 10.0 * s), 1.15 * s, fill);
  canvas.drawCircle(Offset(14.9 * s, 10.0 * s), 1.15 * s, fill);
  final smile = Path()
    ..moveTo(8.4 * s, 14.2 * s)
    ..quadraticBezierTo(12.0 * s, 17.4 * s, 15.6 * s, 14.2 * s);
  canvas.drawPath(smile, p);
}

void _drawFolderSync(Canvas canvas, Size size, Color color) {
  final s = size.width / 24.0;
  final p = _strokePaint(color, 1.65 * s);
  final folder = Path()
    ..moveTo(3.0 * s, 7.2 * s)
    ..quadraticBezierTo(3.0 * s, 5.2 * s, 5.0 * s, 5.2 * s)
    ..lineTo(9.2 * s, 5.2 * s)
    ..lineTo(11.0 * s, 7.2 * s)
    ..lineTo(19.0 * s, 7.2 * s)
    ..quadraticBezierTo(21.0 * s, 7.2 * s, 21.0 * s, 9.2 * s)
    ..lineTo(21.0 * s, 17.0 * s)
    ..quadraticBezierTo(21.0 * s, 19.0 * s, 19.0 * s, 19.0 * s)
    ..lineTo(5.0 * s, 19.0 * s)
    ..quadraticBezierTo(3.0 * s, 19.0 * s, 3.0 * s, 17.0 * s)
    ..close();
  canvas.drawPath(folder, p);
  final sp = _strokePaint(color, 1.45 * s);
  canvas.drawArc(
    Rect.fromCenter(
      center: Offset(12.0 * s, 13.2 * s),
      width: 6.2 * s,
      height: 6.2 * s,
    ),
    -math.pi * 0.75,
    math.pi * 0.85,
    false,
    sp,
  );
  canvas.drawArc(
    Rect.fromCenter(
      center: Offset(12.0 * s, 13.2 * s),
      width: 6.2 * s,
      height: 6.2 * s,
    ),
    math.pi * 0.25,
    math.pi * 0.85,
    false,
    sp,
  );
}
