import 'package:flutter/widgets.dart';

import '../direct_api_types.dart';
import 'appearance.dart';
import 'stylesheet.dart';

/// A theme color read from its hex (`#rgb`, `#rrggbb` or `#rrggbbaa`), at
/// [opacity] when given; `null` where the hex is unreadable.
Color? hexColor(String hex, [double? opacity]) {
  final trimmed = hex.trim();

  if (!trimmed.startsWith('#')) {
    return null;
  }

  var digits = trimmed.substring(1);

  if (![3, 6, 8].contains(digits.length) ||
      !RegExp(r'^[0-9a-fA-F]+$').hasMatch(digits)) {
    return null;
  }

  if (digits.length == 3) {
    digits = [for (final digit in digits.split('')) '$digit$digit'].join();
  }

  final value = int.parse(digits, radix: 16);
  final hasOpacity = digits.length == 8;
  final rgb = hasOpacity ? value >> 8 : value;
  final alpha = opacity ?? (hasOpacity ? (value & 0xFF) / 255 : 1.0);

  return Color.from(
    alpha: alpha.clamp(0, 1).toDouble(),
    red: ((rgb >> 16) & 0xFF) / 255,
    green: ((rgb >> 8) & 0xFF) / 255,
    blue: (rgb & 0xFF) / 255,
  );
}

/// The main button's pressed shade of [color], derived as the brand
/// palette derives the theme's hover color from the button's: a dark color
/// moved toward white, any other toward black.
Color pressedShade(Color color) {
  final dark = color.computeLuminance() < SheetButton.pressedLightenBelow;

  return Color.lerp(
    color,
    dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
    dark ? SheetButton.pressedLighten : SheetButton.pressedDarken,
  )!;
}

/// How the sign-in and account forms lay their screens out.
enum CanopyFormLayout {
  /// As the hosted pages do: a card centred on the background where there
  /// is room, and on a narrower space than the Environment's breakpoint the
  /// card from edge to edge.
  automatic,

  /// The card centred on the background at every width.
  card,

  /// No card: each screen straight on the card's surface from edge to edge,
  /// with no edge, corners or shadow, for a form the app places in a frame
  /// of its own.
  bare,
}

/// A red, green or amber status's colors.
@immutable
class ResolvedStatus {
  /// A status in these colors.
  const ResolvedStatus(this.accent, this.tint, this.line, this.ink);

  /// The mark's color.
  final Color accent;

  /// The panel's fill.
  final Color tint;

  /// The panel's edge.
  final Color line;

  /// The words' color.
  final Color ink;
}

/// The theme's colors for the scheme drawn, with what the app laid over
/// them.
@immutable
class ResolvedColors {
  /// Colors with these values.
  const ResolvedColors({
    required this.background,
    required this.footer,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.fieldBackground,
    required this.text,
    required this.textSecondary,
    required this.textMuted,
    required this.line,
    required this.fieldBorder,
    required this.button,
    required this.buttonText,
    required this.buttonPressed,
    required this.link,
    required this.dangerButton,
    required this.dangerButtonText,
    required this.focus,
    required this.tint,
    required this.tintStrong,
    required this.error,
    required this.red,
    required this.green,
    required this.amber,
  });

  /// The colors [colors] names, each unreadable one in the text color.
  factory ResolvedColors.of(CanopyDirectAuthThemeColors colors) {
    final text = hexColor(colors.text) ?? const Color(0xFF000000);
    Color read(String hex) => hexColor(hex) ?? text;
    ResolvedStatus status(CanopyDirectAuthThemeStatus status) => ResolvedStatus(
      read(status.accent),
      read(status.tint),
      read(status.line),
      read(status.ink),
    );

    return ResolvedColors(
      background: read(colors.background),
      footer: read(colors.footer),
      surface: read(colors.surface),
      surface2: read(colors.surface2),
      surface3: read(colors.surface3),
      fieldBackground: read(colors.fieldBackground),
      text: text,
      textSecondary: read(colors.textSecondary),
      textMuted: read(colors.textMuted),
      line: read(colors.line),
      fieldBorder: read(colors.fieldBorder),
      button: read(colors.button),
      buttonText: read(colors.buttonText),
      buttonPressed: read(colors.buttonHover),
      link: read(colors.link),
      dangerButton: read(colors.dangerButton),
      dangerButtonText: read(colors.dangerButtonText),
      focus: read(colors.focus),
      tint: read(colors.tint),
      tintStrong: read(colors.tintStrong),
      error: read(colors.error),
      red: status(colors.status.red),
      green: status(colors.status.green),
      amber: status(colors.status.amber),
    );
  }

  /// Behind the card.
  final Color background;

  /// The footer's links and mark.
  final Color footer;

  /// The card.
  final Color surface;

  /// The second surface: panels on the card.
  final Color surface2;

  /// The third surface.
  final Color surface3;

  /// Inside a field.
  final Color fieldBackground;

  /// The headings and body text.
  final Color text;

  /// Secondary text.
  final Color textSecondary;

  /// Muted text: hints, placeholders.
  final Color textMuted;

  /// Rules and panel edges.
  final Color line;

  /// A field's edge.
  final Color fieldBorder;

  /// The main button's fill.
  final Color button;

  /// The main button's text.
  final Color buttonText;

  /// The main button while pressed: the theme's hover color, or the
  /// pressed shade of the app's accent when it sets one.
  final Color buttonPressed;

  /// Links.
  final Color link;

  /// A button that ends or removes something.
  final Color dangerButton;

  /// The text on [dangerButton].
  final Color dangerButtonText;

  /// The focus ring.
  final Color focus;

  /// The accent's light tint.
  final Color tint;

  /// The accent's stronger tint: the focus halo.
  final Color tintStrong;

  /// A refusal.
  final Color error;

  /// The error status.
  final ResolvedStatus red;

  /// The success status.
  final ResolvedStatus green;

  /// The warning status.
  final ResolvedStatus amber;

  /// These colors with the card's surface behind everything, for a form
  /// with no card.
  ResolvedColors get onSurface => ResolvedColors(
    background: surface,
    footer: footer,
    surface: surface,
    surface2: surface2,
    surface3: surface3,
    fieldBackground: fieldBackground,
    text: text,
    textSecondary: textSecondary,
    textMuted: textMuted,
    line: line,
    fieldBorder: fieldBorder,
    button: button,
    buttonText: buttonText,
    buttonPressed: buttonPressed,
    link: link,
    dangerButton: dangerButton,
    dangerButtonText: dangerButtonText,
    focus: focus,
    tint: tint,
    tintStrong: tintStrong,
    error: error,
    red: red,
    green: green,
    amber: amber,
  );

  /// These colors, with the app's [appearance] laid over them in the [dark]
  /// or light form.
  ResolvedColors over(CanopyFormAppearance appearance, {required bool dark}) {
    final accent = appearance.accent?.of(dark: dark);

    return ResolvedColors(
      background: appearance.background?.of(dark: dark) ?? background,
      footer: footer,
      surface: appearance.surface?.of(dark: dark) ?? surface,
      surface2: surface2,
      surface3: surface3,
      fieldBackground: fieldBackground,
      text: appearance.text?.of(dark: dark) ?? text,
      textSecondary: textSecondary,
      textMuted: textMuted,
      line: line,
      fieldBorder: fieldBorder,
      button: accent ?? button,
      buttonText: appearance.buttonText?.of(dark: dark) ?? buttonText,
      buttonPressed: accent == null ? buttonPressed : pressedShade(accent),
      link: accent ?? link,
      dangerButton: dangerButton,
      dangerButtonText: dangerButtonText,
      focus: accent ?? focus,
      tint: tint,
      tintStrong: tintStrong,
      error: error,
      red: red,
      green: green,
      amber: amber,
    );
  }
}

/// The theme's corner radii.
@immutable
class ResolvedRadius {
  /// Radii with these values.
  const ResolvedRadius({
    required this.control,
    required this.card,
    required this.panel,
    required this.mark,
    required this.icon,
  });

  /// Fields and buttons.
  final double control;

  /// The card.
  final double card;

  /// Alerts and panels on the card.
  final double panel;

  /// The mark above a heading.
  final double mark;

  /// A method row's icon tile.
  final double icon;
}

/// One layer of the card's shadow.
@immutable
class ResolvedShadow {
  /// A layer with these values.
  const ResolvedShadow(this.color, this.blur, this.x, this.y, this.spread);

  /// The layer [layer] names, or `null` when its color is unreadable.
  static ResolvedShadow? of(CanopyDirectAuthThemeShadowLayer layer) {
    final color = hexColor(layer.color, layer.opacity);

    return color == null
        ? null
        : ResolvedShadow(color, layer.blur, layer.x, layer.y, layer.spread);
  }

  /// Its color, at its opacity.
  final Color color;

  /// How far it blurs.
  final double blur;

  /// How far it is moved across.
  final double x;

  /// How far it is moved down.
  final double y;

  /// How far it spreads beyond the card.
  final double spread;

  /// As a [BoxShadow].
  BoxShadow get box => BoxShadow(
    color: color,
    blurRadius: blur,
    spreadRadius: spread,
    offset: Offset(x, y),
  );
}

/// The card as drawn at this width.
@immutable
class ResolvedCard {
  /// A card with these values.
  const ResolvedCard({
    required this.bordered,
    required this.borderWidth,
    required this.borderBottomWidth,
    required this.shadow,
    required this.paddingTop,
    required this.paddingInline,
    required this.paddingBottom,
    required this.maxWidth,
    required this.wideMaxWidth,
    required this.columnGap,
    required this.pagePaddingTop,
    required this.pagePaddingBottom,
    required this.pagePaddingInline,
  });

  /// Its edge is drawn in the line color, not the surface's.
  final bool bordered;

  /// Its edge's width.
  final double borderWidth;

  /// Its bottom edge's width, heavier than the sides on a phone.
  final double borderBottomWidth;

  /// Its shadow's layers.
  final List<ResolvedShadow> shadow;

  /// Its padding above the content.
  final double paddingTop;

  /// Its padding each side of the content.
  final double paddingInline;

  /// Its padding below the content.
  final double paddingBottom;

  /// The widest it is drawn.
  final double maxWidth;

  /// The widest a wide screen's card is drawn, such as the account form's.
  final double wideMaxWidth;

  /// The space between the card and the footer.
  final double columnGap;

  /// The page's space above the card.
  final double pagePaddingTop;

  /// The page's space below the footer.
  final double pagePaddingBottom;

  /// The page's space each side of the card.
  final double pagePaddingInline;
}

/// The logo the theme names, in the scheme drawn.
@immutable
class ResolvedLogo {
  /// A logo of [kind] at [url], described as [alt].
  const ResolvedLogo(this.kind, this.url, this.alt);

  /// A full logo, or an icon drawn beside the brand name.
  final CanopyLogoKind kind;

  /// Where it is read from.
  final String url;

  /// What a screen reader says for it.
  final String alt;
}

/// The theme as the widgets draw it: the scheme picked, the compact card
/// below the breakpoint, and what the app's [CanopyFormAppearance] lays over
/// it.
@immutable
class ResolvedTheme {
  /// [theme] drawn [dark] or light in [width] logical pixels, with
  /// [appearance] over it, on [platform] at the reader's [textScaler], in
  /// [layout].
  factory ResolvedTheme(
    CanopyDirectAuthTheme theme, {
    required bool dark,
    required double width,
    CanopyFormAppearance appearance = const CanopyFormAppearance(),
    TargetPlatform platform = TargetPlatform.android,
    TextScaler textScaler = TextScaler.noScaling,
    CanopyFormLayout layout = CanopyFormLayout.automatic,
  }) {
    final metrics = theme.metrics;
    final small = metrics.compact;
    final full = metrics.card;
    final bare = layout == CanopyFormLayout.bare;
    final compact = switch (layout) {
      CanopyFormLayout.automatic => compactAt(width, theme),
      CanopyFormLayout.card => false,
      CanopyFormLayout.bare => true,
    };
    final laid = ResolvedColors.of(dark ? theme.dark : theme.light)
        .over(appearance, dark: dark);
    final colors = bare ? laid.onSurface : laid;

    return ResolvedTheme._(
      metrics: metrics,
      dark: dark,
      width: width,
      isCompact: compact,
      platform: platform,
      textScaler: textScaler,
      colors: colors,
      radius: ResolvedRadius(
        control: appearance.controlRadius ?? theme.radius.control,
        card: bare
            ? 0
            : appearance.cardRadius ??
                  (compact ? small.cardRadius : theme.radius.card),
        panel: theme.radius.panel,
        mark: theme.radius.mark,
        icon: theme.radius.icon,
      ),
      card: ResolvedCard(
        bordered: compact || theme.card.bordered,
        borderWidth: bare
            ? 0
            : compact
            ? small.cardBorderWidth
            : theme.card.borderWidth,
        borderBottomWidth: bare
            ? 0
            : compact
            ? small.cardBorderBottomWidth
            : theme.card.borderWidth,
        shadow: [
          if (!bare)
            for (final layer in compact ? small.cardShadow : theme.card.shadow)
              ?ResolvedShadow.of(layer),
        ],
        paddingTop: compact ? small.cardPaddingTop : full.paddingTop,
        paddingInline: compact ? small.cardPaddingInline : full.paddingInline,
        paddingBottom: compact ? small.cardPaddingBottom : full.paddingBottom,
        maxWidth: full.maxWidth,
        wideMaxWidth: full.wideMaxWidth,
        columnGap: compact ? small.columnGap : full.columnGap,
        // The compact card runs from edge to edge with nothing above it, as
        // the hosted pages draw it: the theme names only the space under it.
        pagePaddingTop: compact ? 0 : full.pagePaddingBlock,
        pagePaddingBottom: compact
            ? small.pagePaddingBottom
            : full.pagePaddingBlock,
        pagePaddingInline: compact ? 0 : full.pagePaddingInline,
      ),
      headingFont:
          appearance.headingFontFamily ?? family(theme.fonts.heading, platform),
      bodyFont: appearance.bodyFontFamily ?? family(theme.fonts.body, platform),
      headingFontSize: compact
          ? small.headingFontSize
          : metrics.heading.fontSize,
      logo: switch (theme.brand?.logo) {
        final logo? => ResolvedLogo(
          logo.kind,
          dark ? logo.darkUrl : logo.url,
          logo.alt,
        ),
        null => null,
      },
      brandName: theme.brand?.name,
      appLogo: appearance.logo,
      codesColumns: compact ? small.codesColumns : metrics.codes.columns,
      codesFontSize: compact ? small.codesFontSize : metrics.codes.fontSize,
      codesLetterSpacing: compact ? small.codesLetterSpacing : 0,
      codesPaddingBlock: compact
          ? small.codesPadding
          : metrics.codes.paddingBlock,
      codesPaddingInline: compact
          ? small.codesPadding
          : metrics.codes.paddingInline,
      fieldPairColumns: compact
          ? small.fieldPairColumns
          : metrics.fields.pairColumns,
    );
  }

  const ResolvedTheme._({
    required this.metrics,
    required this.dark,
    required this.width,
    required this.isCompact,
    required this.platform,
    required this.textScaler,
    required this.colors,
    required this.radius,
    required this.card,
    required this.headingFont,
    required this.bodyFont,
    required this.headingFontSize,
    required this.logo,
    required this.brandName,
    required this.appLogo,
    required this.codesColumns,
    required this.codesFontSize,
    required this.codesLetterSpacing,
    required this.codesPaddingBlock,
    required this.codesPaddingInline,
    required this.fieldPairColumns,
  });

  /// The measures the theme sends.
  final CanopyDirectAuthThemeMetrics metrics;

  /// Drawn dark.
  final bool dark;

  /// The width the form is drawn in.
  final double width;

  /// Below the theme's breakpoint, the card runs edge to edge, as the hosted
  /// pages draw it on a phone.
  final bool isCompact;

  /// The platform drawn on, which names the system font families.
  final TargetPlatform platform;

  /// The reader's text scale, which sets the size text is drawn at.
  final TextScaler textScaler;

  /// The colors.
  final ResolvedColors colors;

  /// The corner radii.
  final ResolvedRadius radius;

  /// The card.
  final ResolvedCard card;

  /// The headings' family, or `null` for the system's sans serif.
  final String? headingFont;

  /// The body text's family, or `null` for the system's sans serif.
  final String? bodyFont;

  /// The heading's size at this width.
  final double headingFontSize;

  /// The theme's logo.
  final ResolvedLogo? logo;

  /// The theme's brand name.
  final String? brandName;

  /// The app's logo, drawn in place of the theme's.
  final ImageProvider? appLogo;

  /// The recovery codes' columns at this width.
  final int codesColumns;

  /// The recovery codes' size at this width.
  final double codesFontSize;

  /// The recovery codes' letter spacing at this width, in ems.
  final double codesLetterSpacing;

  /// The recovery codes' padding above and below, at this width.
  final double codesPaddingBlock;

  /// The recovery codes' padding each side, at this width.
  final double codesPaddingInline;

  /// How many columns a pair of fields is drawn in: one in the compact
  /// layout.
  final int fieldPairColumns;

  /// The card leads with a brand: the app's logo, or the theme's logo or
  /// name.
  bool get showsBrand => appLogo != null || logo != null || brandName != null;

  /// The monospaced family on this platform, for codes.
  String get monospace => platform == TargetPlatform.iOS
      ? SheetFonts.iosMonospace
      : SheetFonts.androidMonospace;

  /// Body text at [size] in [color] and [weight], at the theme's line height
  /// unless another is given, in the body family unless another is given,
  /// spaced by [letterSpacing] beyond the font's own tracking. With neither
  /// it is left unset, so a text field keeps the spacing of its own style.
  TextStyle body(
    double size,
    Color color, {
    int weight = SheetWeight.regular,
    double? lineHeight,
    String? family,
    bool monospace = false,
    double? letterSpacing,
  }) {
    final drawnIn = monospace ? this.monospace : (family ?? bodyFont);
    final tracking = drawnIn == null
        ? systemTracking(platform, textScaler.scale(size))
        : null;

    return TextStyle(
      color: color,
      fontSize: size,
      fontWeight: weightOf(weight),
      fontFamily: drawnIn,
      fontFamilyFallback: monospace ? SheetFonts.monospaceFallback : null,
      letterSpacing: tracking == null
          ? letterSpacing
          : tracking + (letterSpacing ?? 0),
      height: lineHeight ?? metrics.text.lineHeight,
      leadingDistribution: TextLeadingDistribution.even,
      decorationColor: color,
    );
  }

  /// The tracking the system font is drawn with at [drawnSize] on
  /// [platform]: iOS's own, which Flutter does not set, and `null` on
  /// Android, where Flutter draws the font as the system does. Letter
  /// spacing is not scaled with the text, so it is read at the size the text
  /// is drawn at.
  static double? systemTracking(TargetPlatform platform, double drawnSize) =>
      platform == TargetPlatform.iOS ? SystemTracking.at(drawnSize) : null;

  /// Whether [width] is below [theme]'s breakpoint.
  static bool compactAt(double width, CanopyDirectAuthTheme theme) =>
      width < theme.metrics.compact.breakpoint;

  /// Whether the form is drawn dark: the app's [chosen] scheme where it
  /// chose light or dark, or the device's setting where it chose the
  /// system's; else the Environment's [environment] scheme where it fixes
  /// one; else the device's setting, [deviceDark].
  static bool schemeIsDark({
    required CanopyColorScheme? chosen,
    required CanopyColorScheme environment,
    required bool deviceDark,
  }) {
    for (final scheme in [chosen, environment]) {
      if (scheme == CanopyColorScheme.dark) {
        return true;
      }

      if (scheme == CanopyColorScheme.light) {
        return false;
      }

      if (scheme == CanopyColorScheme.system) {
        return deviceDark;
      }
    }

    return deviceDark;
  }

  /// The system family of the theme's font kind on [platform], or `null`
  /// for the system's sans serif.
  static String? family(
    CanopyDirectAuthThemeFont? font,
    TargetPlatform platform,
  ) {
    final ios = platform == TargetPlatform.iOS;

    return switch (font?.kind) {
      CanopyFontKind.serif =>
        ios ? SheetFonts.iosSerif : SheetFonts.androidSerif,
      CanopyFontKind.monospace =>
        ios ? SheetFonts.iosMonospace : SheetFonts.androidMonospace,
      _ => null,
    };
  }

  /// A CSS weight as a [FontWeight] (1 to 1000).
  static FontWeight weightOf(int css) => FontWeight(css.clamp(1, 1000));
}
