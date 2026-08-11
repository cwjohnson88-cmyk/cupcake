import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Cupcake brand system — a PROVISIONAL warm palette (cocoa, raspberry,
/// cream). Structure mirrors the sibling app so a designer can swap the
/// values without touching any layout code.
/// Original note: the "Cellar" palette and the Marcellus / Spectral
/// type pairing, per the design package.
///
/// [dark] is set from the user's theme choice before the tree builds; the
/// colour getters return the light or dark value accordingly.
class Brand {
  static bool dark = false;

  // ---------------------------------------------------------------- colour
  /// App background. Warm cream paper in light, near-black green in dark —
  /// never pure white or pure black.
  static Color get paper =>
      dark ? const Color(0xFF1E1512) : const Color(0xFFFDF6F0);

  /// Panel and nav-bar fills.
  static Color get wash =>
      dark ? const Color(0xFF2A1E1A) : const Color(0xFFF7EBE4);

  /// Body text. Measured 15.76:1 on paper (light), 14.76:1 (dark).
  static Color get ink =>
      dark ? const Color(0xFFF2E7E0) : const Color(0xFF241B18);

  /// Recessed secondary prose. One step, per the ruling — both legacy tokens
  /// resolve to it so nothing has to be renamed at 27 call sites.
  static Color get inkSoft =>
      dark ? const Color(0xFFDCCCC5) : const Color(0xFF473834);
  static Color get inkQuiet => inkSoft;

  /// Placeholder labels on empty states, and disabled controls. NOT a text
  /// colour — it deliberately does not clear AA, which is correct for
  /// disabled and the reason nothing readable may use it.
  static Color get faint =>
      dark ? const Color(0xFF7A6660) : const Color(0xFFA89189);

  /// Secondary text, values, captions. Measured 6.02:1 on paper (light),
  /// 7.35:1 (dark).
  static Color get muted =>
      dark ? const Color(0xFFB5A29C) : const Color(0xFF6E5A55);

  /// Every divider and rule in the UI.
  static Color get rule =>
      dark ? const Color(0xFF3A2A24) : const Color(0xFFEFE0D6);

  /// The deep green ground: icon background, sidebar, primary buttons.
  ///
  /// This is a FILL, not a text colour. It is the same value in both themes,
  /// so it is unreadable as text on the dark paper — use [leaf] for text and
  /// icons.
  static const Color leafFill = Color(0xFF4A2C22);

  /// Darkest ground — dark-theme paper and the splash.
  static const Color inkGreen = Color(0xFF1E1512);

  /// The accent for TEXT and ICONS. Deep green on light paper; the package's
  /// dark palette contains no light green, so the dark accent is brass.
  static Color get leaf =>
      dark ? const Color(0xFFE8A0B4) : const Color(0xFF4A2C22);

  /// The wordmark and the mark. Measured 6.08:1 on paper — unlike the palette
  /// this was forked from, it clears AA at any size. [brassText] remains the
  /// small-text value for consistency with the rest of the system.
  static Color get wordGold =>
      dark ? const Color(0xFFE8A0B4) : const Color(0xFF9C3D5A);

  /// Rules, secondary buttons, selected states. Measured 3.79:1 on paper, so
  /// it is a SURFACE and large-text value only — [brassText] for small text.
  static const Color brass = Color(0xFFC25E7A);

  /// Brass used as small text — darkened to clear AA. Measured 7.07:1.
  static Color get brassText =>
      dark ? const Color(0xFFE8A0B4) : const Color(0xFF8E3550);

  /// Kept for call sites that used the old accent gold.
  static Color get gold => dark ? const Color(0xFFE8A0B4) : brass;

  /// Destructive actions and allergy warnings only. Never decorative.
  static Color get chili =>
      dark ? const Color(0xFFE0876B) : const Color(0xFFA83A2B);

  /// The foreground for anything sitting ON a filled surface.
  ///
  /// Paper on the deep cocoa (11.71:1), ink on the raspberry (4.42:1 — paper
  /// on that same fill measures only 3.79:1, which is why this is computed
  /// rather than fixed).
  static Color onFill(Color fill) =>
      ThemeData.estimateBrightnessForColor(fill) == Brightness.dark
          ? const Color(0xFFFDF6F0)
          : const Color(0xFF1E1512);

  // ------------------------------------------------------------ typography
  /// Display only — one weight, no italic, never more than about five words.
  static const String displayFace = 'Marcellus';

  /// Everything else.
  static const String textFace = 'Spectral';

  /// Screen and record titles.
  static TextStyle get display => TextStyle(
      fontFamily: displayFace,
      fontSize: 22,
      letterSpacing: 0.66,
      color: ink,
      fontFeatures: const [FontFeature.liningFigures()]);

  /// Small-caps section label. Structural, so it takes Leaf — brass small
  /// text ([brassText]) is for the actionable things: filter chips, inline
  /// "see all" links, chevrons, status-badge outlines.
  static TextStyle get eyebrow => TextStyle(
      fontFamily: displayFace, fontSize: 11, letterSpacing: 2.2, color: leaf);

  /// Lists and tables — tabular figures so columns of money line up.
  static TextStyle get tabular => TextStyle(
      fontFamily: textFace,
      fontSize: 14,
      height: 1.45,
      color: ink,
      fontFeatures: const [
        FontFeature.liningFigures(),
        FontFeature.tabularFigures()
      ]);

  /// Caption and note.
  static TextStyle get caption => TextStyle(
      fontFamily: textFace,
      fontSize: 13,
      fontStyle: FontStyle.italic,
      color: muted);

  /// Legacy name carried over from the fork — kept so old call sites compile.
  static TextStyle get thai => TextStyle(color: leaf, height: 1.6);

  static ThemeData themeFor(bool d) {
    final bg = d ? const Color(0xFF1E1512) : const Color(0xFFFDF6F0);
    final fg = d ? const Color(0xFFF2E7E0) : const Color(0xFF241B18);
    final base = ThemeData(
      useMaterial3: true,
      brightness: d ? Brightness.dark : Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: leafFill,
        brightness: d ? Brightness.dark : Brightness.light,
      ).copyWith(surface: bg),
      scaffoldBackgroundColor: bg,
      fontFamily: textFace, // Spectral unless a widget asks for display
    );
    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: bg,
        foregroundColor: fg,
        elevation: 0,
        centerTitle: true,
      ),
      textTheme:
          _lining(base.textTheme.apply(bodyColor: fg, displayColor: fg)),
      dividerTheme: DividerThemeData(
          color: d ? const Color(0xFF3A2A24) : const Color(0xFFEFE0D6)),
    );
  }

  /// Ask for lining figures explicitly. Spectral already defaults to them —
  /// its zeros are just unusually wide and round, which reads as old-style at
  /// a glance. Stating it means a future font swap can't silently drop
  /// x-height zeros into the money columns.
  static TextTheme _lining(TextTheme t) {
    const f = [FontFeature.liningFigures()];
    TextStyle? w(TextStyle? s) => s?.copyWith(fontFeatures: f);
    return TextTheme(
      displayLarge: w(t.displayLarge),
      displayMedium: w(t.displayMedium),
      displaySmall: w(t.displaySmall),
      headlineLarge: w(t.headlineLarge),
      headlineMedium: w(t.headlineMedium),
      headlineSmall: w(t.headlineSmall),
      titleLarge: w(t.titleLarge),
      titleMedium: w(t.titleMedium),
      titleSmall: w(t.titleSmall),
      bodyLarge: w(t.bodyLarge),
      bodyMedium: w(t.bodyMedium),
      bodySmall: w(t.bodySmall),
      labelLarge: w(t.labelLarge),
      labelMedium: w(t.labelMedium),
      labelSmall: w(t.labelSmall),
    );
  }

  // -------------------------------------------------------------- wordmark
  /// The Cupcake wordmark: letterspaced inscriptional capitals between two
  /// hairline rules, with the accent on the É.
  ///
  /// Tracking is 0.26em, tightening to 0.20em below 24px. The rules span the
  /// tracked width of the word, with the trailing track subtracted so the word
  /// sits optically centred between them.
  ///
  /// The mark never scales with the user's font-size setting — it is a logo.
  /// [onDark] forces the light-on-dark brass — for the desktop sidebar, which
  /// is always the deep green ground even when the app is in light theme.
  static Widget wordmark(
      {double size = 22, bool tagline = true, bool onDark = false}) {
    final markColor = onDark ? const Color(0xFFE8A0B4) : wordGold;
    final track = size >= 24 ? 0.26 : 0.20;
    final ls = size * track;
    final style = TextStyle(
      fontFamily: displayFace,
      fontSize: size,
      letterSpacing: ls,
      height: 1.0,
      color: markColor,
    );
    // Measure so the rules match the tracked word exactly.
    final tp = TextPainter(
      text: TextSpan(text: 'CUPCAKE', style: style),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout();
    final wordWidth = tp.width - ls; // drop the trailing track
    final capHeight = size * 0.70;
    // 1.6% of cap height, floored at a whole logical pixel so it can never
    // round to a half pixel and grey out on Android.
    final hair = math.max(capHeight * 0.016, 1.0);
    final gap = size * 0.30;

    Widget hairline() => SizedBox(
        width: wordWidth, height: hair, child: ColoredBox(color: markColor));

    return Column(mainAxisSize: MainAxisSize.min, children: [
      hairline(),
      SizedBox(height: gap),
      SizedBox(
        width: wordWidth,
        child: Text('CUPCAKE',
            style: style,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            textScaler: TextScaler.noScaling),
      ),
      SizedBox(height: gap),
      hairline(),
      // Below an 11px tagline the ruling is to drop it rather than set it
      // smaller.
      if (tagline && size * 0.40 >= 11) ...[
        SizedBox(height: size * 0.125),
        _tagline(size * 0.40),
      ],
    ]);
  }

  /// The tagline, tracked 0.20em with the trailing track removed so it stays
  /// optically centred under the rules. Lower case always.
  static Widget _tagline(double size) {
    final ls = size * 0.20;
    final st = TextStyle(
      fontFamily: textFace,
      fontStyle: FontStyle.italic,
      fontSize: size,
      letterSpacing: ls,
      height: 1.0,
      color: muted,
    );
    final tp = TextPainter(
      text: TextSpan(text: 'baked to order', style: st),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout();
    return SizedBox(
      width: tp.width - ls,
      child: Text('baked to order',
          style: st,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.visible,
          textScaler: TextScaler.noScaling),
    );
  }
}
