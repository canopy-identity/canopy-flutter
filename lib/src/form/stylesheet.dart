// The measures the hosted pages' stylesheet fixes and the theme does not
// send, copied from the rule each mirrors, so the form's widgets hold no
// number of their own. Everything the theme sends
// (`CanopyDirectAuthThemeMetrics`) is read from it instead. Sizes are in CSS
// pixels, drawn as logical pixels; text sizes are scaled by the reader's text
// scale, and so are the heights of the controls that hold text.

import 'dart:ui' show TextHeightBehavior, TextLeadingDistribution;

/// The measures that belong to no one part.
abstract final class Sheet {
  /// Drawn in full, not faded.
  static const double opaque = 1;

  /// A text's line height applies between its lines, not above its first
  /// or below its last.
  static const TextHeightBehavior textHeight = TextHeightBehavior(
    applyHeightToFirstAscent: false,
    applyHeightToLastDescent: false,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// How long a focused field takes to scroll into view.
  static const Duration intoView = Duration(milliseconds: 200);

  /// The one-pixel edges: `border:1px solid` on alerts, panels and the mark,
  /// the divider's rules (`.hp-divider::before{height:1px}`) and the
  /// footnote's rule (`.hp-sep{border-top:1px}`).
  static const double hairline = 1;

  /// The line height of a control's own text (`line-height:normal`).
  static const double naturalLineHeight = 1.2;

  /// How long focus is retried for a field only just drawn: five times,
  /// 50 ms apart.
  static const int focusAttempts = 5;

  /// The wait between two tries at focus.
  static const Duration focusStep = Duration(milliseconds: 50);

  /// The marker a refusal in the list of refused fields stands after.
  static const String listMarker = '•';
}

/// The CSS weights the stylesheet sets text in.
abstract final class SheetWeight {
  /// `.hp-optional{font-weight:400}`
  static const int regular = 400;

  /// `.hp-field-error{font-weight:500}`
  static const int medium = 500;

  /// `.hp-show{font-weight:600}`
  static const int semibold = 600;

  /// `.hp-other-factor summary`, `h2{font-weight:650}`
  static const int strong = 650;

  /// `.hp-errors__title{font-weight:700}`
  static const int bold = 700;
}

/// The font families the theme's font kinds are drawn in. The theme's own
/// family is a web font, which an app supplies through
/// `CanopyFormAppearance` when it bundles one.
abstract final class SheetFonts {
  /// The serif family on Android.
  static const String androidSerif = 'serif';

  /// The monospaced family on Android.
  static const String androidMonospace = 'monospace';

  /// The serif family on iOS.
  static const String iosSerif = 'Georgia';

  /// The monospaced family on iOS.
  static const String iosMonospace = 'Menlo';

  /// What a monospaced family falls back to where its first choice is
  /// missing.
  static const List<String> monospaceFallback = [
    'Menlo',
    'Roboto Mono',
    'Courier New',
    'monospace',
  ];

  /// The OpenType feature that sets figures at one width (`tnum`), for
  /// counts and codes.
  static const String tabularFigures = 'tnum';
}

/// The line above the heading. `.hp-context{padding:3px 12px}`
abstract final class SheetContext {
  /// Above and below the words.
  static const double paddingBlock = 3;

  /// Each side of the words.
  static const double paddingInline = 12;
}

/// The step indicator above the heading. `.hp-progress`, `.hp-progress__*`
abstract final class SheetProgress {
  /// `.hp-progress{gap:9px}`
  static const double gap = 9;

  /// `.hp-progress{margin:-6px 0 24px}`: drawn into the card's top padding.
  static const double lift = -6;

  /// The space under the indicator.
  static const double marginBottom = 24;

  /// `.hp-progress__top{min-height:22px}`
  static const double topMinHeight = 22;

  /// `.hp-progress__top{font-size:13.5px}`
  static const double countFontSize = 13.5;

  /// `.hp-progress__bar{gap:4px}`
  static const double segmentGap = 4;

  /// `.hp-progress__segment{height:4px}`
  static const double segmentHeight = 4;

  /// `.hp-progress__segment{border-radius:2px}`
  static const double segmentRadius = 2;

  /// `.hp-progress__segment--done{opacity:.45}`
  static const double doneOpacity = 0.45;

  /// `.hp-progress__labels{gap:8px}`
  static const double labelGap = 8;

  /// `.hp-progress__labels{font-size:12.5px}`
  static const double labelFontSize = 12.5;

  /// `.hp-progress__label{gap:4px}`
  static const double labelIconGap = 4;

  /// `.hp-progress__label svg{width:13px}`
  static const double labelIconSize = 13;
}

/// A field's parts the theme does not size.
abstract final class SheetField {
  /// How strongly selected text is tinted with the focus color.
  static const double selectionOpacity = 0.3;

  /// `.hp-show{font-size:14px}`
  static const double revealFontSize = 14;

  /// `.hp-show{padding:0 14px}`
  static const double revealPaddingInline = 14;

  /// `.hp-under{margin-top:8px}`
  static const double underGap = 8;

  /// `.hp-under{font-size:14px}`
  static const double underFontSize = 14;

  /// `.hp-field-error{gap:6px}`
  static const double errorIconGap = 6;

  /// `.hp-field-error svg{margin-top:2px}`
  static const double errorIconLift = 2;

  /// `.hp-count{font-size:12.5px}`
  static const double countFontSize = 12.5;

  /// `.hp-count-row{margin-top:5px}`
  static const double countGap = 5;

  /// `.hp-input textarea{min-height:100px}`
  static const double longTextMinHeight = 100;

  /// `.hp-input textarea{line-height:1.5}`
  static const double longTextLineHeight = 1.5;

  /// `.hp-input__chevron{width:18px}`
  static const double chevronSize = 18;

  /// `.hp-input select` shows the chosen option on one line.
  static const int choiceLines = 1;

  /// The share of the most characters past which an input's count shows
  /// while it is not focused: the web form's counter (`length > max * 0.8`).
  static const double countShownFrom = 0.8;
}

/// A button's parts the theme does not size.
abstract final class SheetButton {
  /// `.hp-spinner{width:16px}`
  static const double spinnerSize = 16;

  /// `.hp-spinner{border:2px solid}`
  static const double spinnerLineWidth = 2;

  /// `.hp-spinner{animation:hp-spin .8s}`
  static const Duration spinnerTurn = Duration(milliseconds: 800);

  /// The part of the spinner's ring drawn, as a share of a turn: all but its
  /// end side (`border-inline-end-color:transparent`).
  static const double spinnerArc = 0.75;

  /// How much larger than a button's spinner the loading form's is.
  static const double loadingSpinnerScale = 2;

  /// `.hp-button[disabled]{opacity:.5}`: every button while a request is out.
  static const double disabledOpacity = 0.5;

  /// `.hp-button--social{line-height:1.3}`
  static const double socialLineHeight = 1.3;

  /// How far a button's, a method row's or a link's words shrink so that
  /// none of its words is broken across lines at the largest text sizes, as
  /// far as a code shrinks to stay on its line; the stylesheet has no rule
  /// for it.
  static const double leastScale = 0.5;

  /// The brand palette's `buttonHover`: a button color darker than this
  /// luminance is lightened for the pressed shade, any other darkened.
  static const double pressedLightenBelow = 0.18;

  /// How far toward white a dark button color moves when pressed.
  static const double pressedLighten = 0.16;

  /// How far toward black a light button color moves when pressed.
  static const double pressedDarken = 0.12;
}

/// Links and the lines between the parts of a screen.
abstract final class SheetLink {
  /// `.hp-link svg{width:16px}`
  static const double iconSize = 16;

  /// `.hp-link{gap:6px}`
  static const double iconGap = 6;

  /// `.hp-sep{padding-top:20px}`
  static const double footnotePaddingTop = 20;

  /// `.hp-sep{font-size:14.5px}`
  static const double footnoteFontSize = 14.5;
}

/// A message's parts the theme does not size.
abstract final class SheetAlert {
  /// `.hp-alert svg{margin-top:1px}`
  static const double iconLift = 1;

  /// `.hp-errors ul{margin:6px 0 0}`
  static const double listGap = 6;

  /// `.hp-errors ul{padding-inline-start:18px}`
  static const double listIndent = 18;

  /// `.hp-errors li{margin-top:2px}`
  static const double itemGap = 2;
}

/// A checkbox's parts the theme does not size.
abstract final class SheetCheckbox {
  /// `.hp-check input{margin-top:2px}`
  static const double lift = 2;

  /// `.hp-check__hint{margin-top:2px}`
  static const double hintGap = 2;

  /// `.hp-check-wrap--error{padding:12px}`
  static const double errorPadding = 12;

  /// The corner of the box the browser draws for
  /// `.hp-check input{accent-color}`.
  static const double radius = 3;

  /// The box's edge while not ticked.
  static const double edge = 1.5;
}

/// What an invitation offers. `.hp-sum`
abstract final class SheetSummary {
  /// `.hp-sum{padding:4px 14px}`
  static const double paddingBlock = 4;

  /// `.hp-sum{padding:4px 14px}`
  static const double paddingInline = 14;

  /// `.hp-sum>div{grid-template-columns:104px minmax(0,1fr)}`
  static const double termWidth = 104;

  /// `.hp-sum>div{gap:12px}`
  static const double columnGap = 12;

  /// `.hp-sum>div{padding:9px 0}`
  static const double rowPadding = 9;

  /// `.hp-sum>div{font-size:14.5px}`
  static const double fontSize = 14.5;

  /// `.hp-sum dt{font-size:13.5px}`
  static const double termFontSize = 13.5;

  /// `.hp-sum dt{padding-top:1px}`
  static const double termLift = 1;

  /// `@media(max-width:420px){.hp-sum>div{grid-template-columns:1fr}}`
  static const double stackBelow = 421;

  /// `@media(max-width:420px){.hp-sum>div{gap:1px}}`
  static const double stackedGap = 1;
}

/// A statement agreed to by acting. `.hp-consent`
abstract final class SheetConsent {
  /// `.hp-consent{font-size:14px}`
  static const double fontSize = 14;

  /// `.hp-consent{line-height:1.55}`
  static const double lineHeight = 1.55;

  /// `.hp-consent{padding-inline-start:12px}`
  static const double indent = 12;

  /// `.hp-consent{border-inline-start:2px}`
  static const double ruleWidth = 2;
}

/// Who is signed in. `.hp-who`
abstract final class SheetWho {
  /// `.hp-who{gap:10px}`
  static const double gap = 10;

  /// `.hp-who{padding:11px 13px}`
  static const double paddingBlock = 11;

  /// `.hp-who{padding:11px 13px}`
  static const double paddingInline = 13;

  /// `.hp-who{font-size:14.5px}`
  static const double fontSize = 14.5;

  /// `.hp-who{line-height:1.5}`
  static const double lineHeight = 1.5;

  /// `.hp-who svg{width:18px}`
  static const double iconSize = 18;

  /// `.hp-who svg{margin-top:2px}`
  static const double iconLift = 2;
}

/// One way to answer a challenge. `.hp-method`
abstract final class SheetMethod {
  /// `.hp-method__detail{margin-top:1px}`
  static const double detailGap = 1;

  /// The chosen row's inner ring:
  /// `.hp-method[aria-selected="true"]{box-shadow:inset 0 0 0 1px}`
  static const double selectedRing = 1;
}

/// A numbered step's heading. `.hp-step`
abstract final class SheetStep {
  /// `.hp-step{gap:9px}`
  static const double gap = 9;

  /// `.hp-step{font-size:14.5px}`
  static const double fontSize = 14.5;

  /// `.hp-step i{width:24px}`
  static const double badgeSize = 24;

  /// `.hp-step i{font-size:12.5px}`
  static const double badgeFontSize = 12.5;
}

/// Blocks that belong together inside a form, such as one numbered step.
/// `.hp-group`
abstract final class SheetGroup {
  /// `.hp-group{gap:14px}`
  static const double gap = 14;

  /// `.hp-group+.hp-group{padding-top:18px;border-top:1px solid}`
  static const double ruleGap = 18;
}

/// A value with a Copy control. `.hp-copy`
abstract final class SheetCopy {
  /// `.hp-copy{margin-top:6px}`
  static const double lead = 6;

  /// `.hp-copy button{font-size:14px}`
  static const double buttonFontSize = 14;

  /// `.hp-copy button{padding:0 14px}`
  static const double buttonPaddingInline = 14;

  /// `.hp-copy button{gap:6px}`
  static const double buttonGap = 6;

  /// `.hp-copy button svg{width:16px}`
  static const double iconSize = 16;

  /// How long the button says the value was copied: the web form's
  /// `setTimeout(…, 2000)`.
  static const Duration copiedFor = Duration(seconds: 2);
}

/// Buttons of equal weight side by side. `.hp-actions`
abstract final class SheetActions {
  /// `.hp-actions{gap:8px}`, `.hp-actions .hp-button{flex:1}`
  static const double gap = 8;
}

/// Codes in a grid. `.hp-codes`
abstract final class SheetCodes {
  /// `.hp-codes li{white-space:nowrap}`: a code stays on one line.
  static const int lines = 1;

  /// `grid-template-columns:repeat(n,…)` lays out one column at least.
  static const int leastColumns = 1;

  /// How far a code shrinks to stay on its line at the largest text sizes,
  /// where the web form's would run past its column; the stylesheet has no
  /// rule for it.
  static const double leastScale = 0.5;
}

/// A part that opens and closes. `.hp-other-factor`
abstract final class SheetDisclosure {
  /// `.hp-other-factor{padding-top:12px}`
  static const double paddingTop = 12;

  /// `.hp-other-factor[open] summary{margin-bottom:4px}`
  static const double openGap = 4;
}

/// The attribution mark, as the web form's `canopy` icon draws it:
/// `<svg viewBox="0 0 28 28">`, leaves at `opacity=".85"`, and branches
/// `stroke-width="1.4" opacity=".7"`.
abstract final class SheetAttribution {
  /// The drawing's view box.
  static const double viewBox = 28;

  /// The two lower leaves' opacity.
  static const double leafOpacity = 0.85;

  /// The branches' stroke width.
  static const double branchWidth = 1.4;

  /// The branches' opacity.
  static const double branchOpacity = 0.7;
}

/// A row's menu and a select's list, as the kit draws `.hp-menu__list`.
abstract final class SheetMenu {
  /// `.hp-menu__list{top:calc(100% + 4px)}`: the gap between the toggle and
  /// the list.
  static const double gap = 4;

  /// `.hp-menu__list{min-width:180px}`
  static const double minWidth = 180;

  /// `.hp-menu__list{padding:4px}`
  static const double padding = 4;

  /// `.hp-menu__list{border:1px solid var(--_hp-border)}`
  static const double borderWidth = 1;

  /// `.hp-menu__list{box-shadow:0 10px 28px -12px rgba(0,0,0,.25)}`
  static const double shadowY = 10;

  /// The shadow's blur.
  static const double shadowBlur = 28;

  /// The shadow's spread.
  static const double shadowSpread = -12;

  /// The shadow's opacity.
  static const double shadowOpacity = 0.25;

  /// `.hp-menu__item{padding:8px 10px}`
  static const double itemPaddingBlock = 8;

  /// `.hp-menu__item{padding:8px 10px}`
  static const double itemPaddingInline = 10;

  /// `.hp-menu__item{font-size:14.5px}`
  static const double itemFontSize = 14.5;
}

/// The failed load before any look was read, drawn in the system's colors
/// with the platforms' own spacing: the sentence, Try again, and Cancel.
abstract final class SheetPlainFailure {
  /// Around the column.
  static const double padding = 24;

  /// Between the sentence, the button and Cancel.
  static const double gap = 16;

  /// The button's corners.
  static const double radius = 8;

  /// The button's edge.
  static const double edge = 1;

  /// The button's least height, the platforms' least touch target.
  static const double minHeight = 44;

  /// The button's padding each side of its words.
  static const double paddingInline = 16;

  /// The button's padding above and below its words.
  static const double paddingBlock = 12;
}
