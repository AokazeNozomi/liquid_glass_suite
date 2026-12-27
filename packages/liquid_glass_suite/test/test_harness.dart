import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_suite/liquid_glass_suite.dart';
import 'package:material_ui/material_ui.dart';

Widget harness({
  required Widget child,
  Brightness brightness = Brightness.dark,
  GlassThemeData theme = const GlassThemeData(),
  bool highContrast = false,
  bool disableAnimations = false,
  bool reduceMotion = false,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(800, 600),
      highContrast: highContrast,
      disableAnimations: disableAnimations,
      reduceMotion: reduceMotion,
    ),
    child: MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: GlassTheme(
        data: theme,
        child: Scaffold(body: child),
      ),
    ),
  );
}

Widget wrapApp(
  Widget child, {
  Brightness brightness = Brightness.dark,
  bool highContrast = false,
  bool reduceTransparency = false,
  bool disableAnimations = false,
  GlassFeedback feedback = const NoopGlassFeedback(),
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(800, 900),
      highContrast: highContrast,
      disableAnimations: disableAnimations,
    ),
    child: MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: GlassTheme(
        data: GlassThemeData(
          profile: GlassOpticalProfile.clear,
          brightness: brightness,
          reduceTransparency: reduceTransparency,
          feedback: feedback,
        ),
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

Widget wrapCupertinoApp(
  Widget child, {
  Brightness rootBrightness = Brightness.light,
  Brightness? scopedBrightness,
  GlassThemeData theme = const GlassThemeData(),
}) {
  Widget body = child;
  if (scopedBrightness != null) {
    body = CupertinoTheme(
      data: CupertinoThemeData(brightness: scopedBrightness),
      child: body,
    );
  }
  return CupertinoApp(
    theme: CupertinoThemeData(brightness: rootBrightness),
    home: GlassTheme(
      data: theme,
      child: CupertinoPageScaffold(child: body),
    ),
  );
}
