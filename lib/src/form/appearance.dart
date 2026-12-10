import 'package:flutter/widgets.dart';

import '../direct_api_types.dart';

/// A color for the light form and one for the dark form.
@immutable
class CanopyColorPair {
  /// [light] in the light form, [dark] in the dark form.
  const CanopyColorPair({required this.light, required this.dark});

  /// The same [color] in both.
  const CanopyColorPair.both(Color color) : light = color, dark = color;

  /// The color in the light form.
  final Color light;

  /// The color in the dark form.
  final Color dark;

  /// The color for the form drawn [dark] or light.
  Color of({required bool dark}) => dark ? this.dark : light;

  @override
  bool operator ==(Object other) =>
      other is CanopyColorPair && other.light == light && other.dark == dark;

  @override
  int get hashCode => Object.hash(light, dark);
}

/// What the app lays over the Environment's look in the sign-in form. Every
/// value left `null` is the Environment's own, as its theme sets it in the
/// Console.
///
/// A form takes each value from its own `appearance` first, then from the
/// nearest [CanopyFormAppearanceScope] above it, then from the Environment's
/// look. The form never reads the app's own theme: an app that wants the form
/// in its colors fills one from that theme itself.
@immutable
class CanopyFormAppearance {
  /// An appearance with these values; every value left `null` is the
  /// Environment's own.
  const CanopyFormAppearance({
    this.colorScheme,
    this.accent,
    this.buttonText,
    this.background,
    this.surface,
    this.text,
    this.controlRadius,
    this.cardRadius,
    this.headingFontFamily,
    this.bodyFontFamily,
    this.logo,
  });

  /// [CanopyColorScheme.light] or [CanopyColorScheme.dark] to draw the form
  /// so whatever the device's setting; [CanopyColorScheme.system] to follow
  /// the device's setting even where the Environment's theme fixes a scheme;
  /// `null` to follow the Environment's theme, then the device.
  final CanopyColorScheme? colorScheme;

  /// The main button's fill, the links and the focus ring.
  final CanopyColorPair? accent;

  /// The main button's text.
  final CanopyColorPair? buttonText;

  /// Behind the card.
  final CanopyColorPair? background;

  /// The card.
  final CanopyColorPair? surface;

  /// The headings and body text.
  final CanopyColorPair? text;

  /// The corner radius of fields and buttons, in logical pixels.
  final double? controlRadius;

  /// The corner radius of the card, in logical pixels.
  final double? cardRadius;

  /// The headings' font family, one the app bundles; the theme's font kind
  /// (sans serif, serif, monospace) otherwise.
  final String? headingFontFamily;

  /// The body text's font family, one the app bundles; the theme's font kind
  /// (sans serif, serif, monospace) otherwise.
  final String? bodyFontFamily;

  /// The logo above the heading, in place of the one the theme names.
  final ImageProvider? logo;

  /// This appearance, with each value it leaves `null` taken from [other].
  CanopyFormAppearance over(CanopyFormAppearance? other) {
    if (other == null) {
      return this;
    }

    return CanopyFormAppearance(
      colorScheme: colorScheme ?? other.colorScheme,
      accent: accent ?? other.accent,
      buttonText: buttonText ?? other.buttonText,
      background: background ?? other.background,
      surface: surface ?? other.surface,
      text: text ?? other.text,
      controlRadius: controlRadius ?? other.controlRadius,
      cardRadius: cardRadius ?? other.cardRadius,
      headingFontFamily: headingFontFamily ?? other.headingFontFamily,
      bodyFontFamily: bodyFontFamily ?? other.bodyFontFamily,
      logo: logo ?? other.logo,
    );
  }

  /// This appearance with the values given replaced.
  CanopyFormAppearance copyWith({
    CanopyColorScheme? colorScheme,
    CanopyColorPair? accent,
    CanopyColorPair? buttonText,
    CanopyColorPair? background,
    CanopyColorPair? surface,
    CanopyColorPair? text,
    double? controlRadius,
    double? cardRadius,
    String? headingFontFamily,
    String? bodyFontFamily,
    ImageProvider? logo,
  }) => CanopyFormAppearance(
    colorScheme: colorScheme ?? this.colorScheme,
    accent: accent ?? this.accent,
    buttonText: buttonText ?? this.buttonText,
    background: background ?? this.background,
    surface: surface ?? this.surface,
    text: text ?? this.text,
    controlRadius: controlRadius ?? this.controlRadius,
    cardRadius: cardRadius ?? this.cardRadius,
    headingFontFamily: headingFontFamily ?? this.headingFontFamily,
    bodyFontFamily: bodyFontFamily ?? this.bodyFontFamily,
    logo: logo ?? this.logo,
  );

  @override
  bool operator ==(Object other) =>
      other is CanopyFormAppearance &&
      other.colorScheme == colorScheme &&
      other.accent == accent &&
      other.buttonText == buttonText &&
      other.background == background &&
      other.surface == surface &&
      other.text == text &&
      other.controlRadius == controlRadius &&
      other.cardRadius == cardRadius &&
      other.headingFontFamily == headingFontFamily &&
      other.bodyFontFamily == bodyFontFamily &&
      other.logo == logo;

  @override
  int get hashCode => Object.hash(
    colorScheme,
    accent,
    buttonText,
    background,
    surface,
    text,
    controlRadius,
    cardRadius,
    headingFontFamily,
    bodyFontFamily,
    logo,
  );
}

/// Sets the [CanopyFormAppearance] of every sign-in form below it, as an app
/// sets its look once for all its screens:
///
/// ```dart
/// CanopyFormAppearanceScope(
///   appearance: const CanopyFormAppearance(controlRadius: 12, cardRadius: 20),
///   child: child,
/// )
/// ```
///
/// A form's own `appearance` comes before it, value by value.
class CanopyFormAppearanceScope extends InheritedWidget {
  /// [appearance] for every form in [child].
  const CanopyFormAppearanceScope({
    super.key,
    required this.appearance,
    required super.child,
  });

  /// What the forms below lay over the Environment's look.
  final CanopyFormAppearance appearance;

  /// The appearance of the nearest scope above [context], or `null` where
  /// there is none. A widget that reads it is rebuilt when it changes.
  static CanopyFormAppearance? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<CanopyFormAppearanceScope>()
      ?.appearance;

  @override
  bool updateShouldNotify(CanopyFormAppearanceScope oldWidget) =>
      appearance != oldWidget.appearance;
}
