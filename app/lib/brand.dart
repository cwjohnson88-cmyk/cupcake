import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Cupcake brand system — the **Slate & butter** palette, per the delivered
/// design package (`design/delivered`), with the light theme warmed on the
/// owner's instruction: warm surfaces, and the butter promoted to the light
/// accent so the metal appears in light mode instead of only in dark.
/// Slate is kept for structure — buttons, nav and the icon ground.
/// Type pairing is unchanged — Marcellus display, Spectral text, both SIL OFL.
///
/// [dark] is set from the user's theme choice before the tree builds; the
/// colour getters return the light or dark value accordingly.
class Brand {
  static bool dark = false;

  // ---------------------------------------------------------------- colour
  /// App background. Warm cream paper in light, near-black green in dark —
  /// never pure white or pure black.
  static Color get paper =>
      dark ? const Color(0xFF15181A) : const Color(0xFFF6F2EA);

  /// Panel and nav-bar fills.
  static Color get wash =>
      dark ? const Color(0xFF202527) : const Color(0xFFEDE7DA);

  /// Body text. Measured 15.37:1 on paper (light), 15.11:1 (dark).
  static Color get ink =>
      dark ? const Color(0xFFE9EDEC) : const Color(0xFF1E1B16);

  /// Recessed secondary prose. One step, per the ruling — both legacy tokens
  /// resolve to it so nothing has to be renamed at 27 call sites.
  static Color get inkSoft =>
      dark ? const Color(0xFFCBD2D1) : const Color(0xFF403A31);
  static Color get inkQuiet => inkSoft;

  /// Placeholder labels on empty states, and disabled controls. NOT a text
  /// colour — it deliberately does not clear AA, which is correct for
  /// disabled and the reason nothing readable may use it.
  static Color get faint =>
      dark ? const Color(0xFF667073) : const Color(0xFF9E9584);

  /// Secondary text, values, captions. Measured 5.89:1 on paper (light),
  /// 7.01:1 (dark).
  static Color get muted =>
      dark ? const Color(0xFF9BA4A6) : const Color(0xFF655C4E);

  /// Every divider and rule in the UI.
  static Color get rule =>
      dark ? const Color(0xFF2C3235) : const Color(0xFFE0D8C8);

  /// The deep green ground: icon background, sidebar, primary buttons.
  ///
  /// This is a FILL, not a text colour. It is the same value in both themes,
  /// so it is unreadable as text on the dark paper — use [leaf] for text and
  /// icons.
  static const Color leafFill = Color(0xFF253338);

  /// Darkest ground — dark-theme paper and the splash.
  static const Color inkGreen = Color(0xFF15181A);

  /// The accent for TEXT and ICONS — the deep butter on light paper, the
  /// lighter butter on dark.
  ///
  /// Design's light accent was slate, which left the light theme entirely
  /// monochrome: the metal only ever appeared on surfaces and in dark mode.
  /// This is the deep butter instead (5.70:1), so section labels, bullets and
  /// icons carry the warmth while [leafFill] keeps the structure slate.
  static Color get leaf =>
      dark ? const Color(0xFFE3C377) : const Color(0xFF7A5A15);

  /// The wordmark and the mark. Measured 9.96:1 on paper (light), 11.39:1
  /// (dark) — it clears AA at any size.
  static Color get wordGold =>
      dark ? const Color(0xFFE8CC86) : const Color(0xFF2E3E44);

  /// The butter. Measured **1.76:1** on light paper, so it is a SURFACE value
  /// ONLY — it fails even the 3:1 bar for large text and UI edges. Design's
  /// sheet calls it "surfaces and large text"; the large-text half of that is
  /// not true on the light paper, so nothing readable may use it.
  /// [brassText] is the value for anything you have to read.
  static const Color brass = Color(0xFFD9B45C);

  /// Butter used as text — darkened to clear AA. Measured 5.70:1 (light),
  /// 11.39:1 (dark).
  static Color get brassText =>
      dark ? const Color(0xFFE8CC86) : const Color(0xFF7A5A15);

  /// Legacy alias for call sites that used the old accent gold.
  ///
  /// It resolves to [brassText], NOT [brass]: the butter surface measures
  /// 1.76:1 on light paper, so anything readable painted in it disappears.
  /// Use [brass] only behind something.
  static Color get gold => brassText;

  /// Destructive actions and allergy warnings only. Never decorative.
  static Color get chili =>
      dark ? const Color(0xFFE08A6E) : const Color(0xFFA33A26);

  /// The foreground for anything sitting ON a filled surface.
  ///
  /// Paper on the slate (11.62:1), ink on the butter (10.6:1 — paper on that
  /// same fill measures only 1.76:1, which is why this is computed rather
  /// than fixed).
  static Color onFill(Color fill) =>
      ThemeData.estimateBrightnessForColor(fill) == Brightness.dark
          ? const Color(0xFFF6F2EA)
          : const Color(0xFF15181A);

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
    final bg = d ? const Color(0xFF15181A) : const Color(0xFFF6F2EA);
    final fg = d ? const Color(0xFFE9EDEC) : const Color(0xFF1E1B16);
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
          color: d ? const Color(0xFF2C3235) : const Color(0xFFE0D8C8)),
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
    final markColor = onDark ? const Color(0xFFE8CC86) : wordGold;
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
    final gap = size * 0.26; // design: 0.30 -> 0.26, per the delivered numbers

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

  /// The tagline, tracked at the word's own 0.26em with the trailing track
  /// removed so it stays optically centred under the rules. Lower case always.
  ///
  /// Roman, not italic: design's ruling is that an italic under a tracked
  /// inscriptional cap reads as a caption apologising for the logo.
  static Widget _tagline(double size) {
    final ls = size * 0.26;
    final st = TextStyle(
      fontFamily: textFace,
      fontSize: size,
      letterSpacing: ls,
      height: 1.0,
      color: muted,
    );
    final tp = TextPainter(
      text: TextSpan(text: 'baked to perfection', style: st),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout();
    return SizedBox(
      width: tp.width - ls,
      child: Text('baked to perfection',
          style: st,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.visible,
          textScaler: TextScaler.noScaling),
    );
  }
}
