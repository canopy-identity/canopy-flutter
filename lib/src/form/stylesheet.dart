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

  /// The text scale from which a row's action goes under its words and a
  /// list's footer and the save bar stack: where iOS's accessibility text
  /// sizes begin (its body text at 28 points over the default 17). The web
  /// form has no rule for it; its rows wrap as the window narrows.
  static const double largeTextScale = 1.65;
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

/// The tracking iOS sets the system font (SF Pro) in at each point size, as
/// Apple publishes it. A native app gets it from the system; Flutter draws
/// the font with none, so the form sets it as letter spacing.
abstract final class SystemTracking {
  /// Each point size Apple lists, with its tracking in thousandths of an em.
  static const List<(double, int)> table = [
    (6, 41),
    (7, 34),
    (8, 26),
    (9, 19),
    (10, 12),
    (11, 6),
    (12, 0),
    (13, -6),
    (14, -11),
    (15, -16),
    (16, -20),
    (17, -26),
    (18, -25),
    (19, -24),
    (20, -23),
    (21, -18),
    (22, -12),
    (23, -4),
    (24, 3),
    (25, 6),
    (26, 8),
    (27, 11),
    (28, 14),
    (29, 14),
    (30, 14),
    (31, 13),
    (32, 13),
    (33, 12),
    (34, 12),
    (35, 11),
    (36, 10),
    (37, 10),
    (38, 10),
    (39, 10),
    (40, 10),
    (41, 9),
    (42, 9),
    (43, 9),
    (44, 8),
    (45, 8),
    (46, 8),
    (47, 8),
    (48, 8),
    (49, 7),
    (50, 7),
    (51, 7),
    (52, 6),
    (53, 6),
    (54, 6),
    (56, 6),
    (58, 5),
    (60, 4),
    (62, 4),
    (64, 4),
    (66, 3),
    (68, 2),
    (70, 2),
    (72, 2),
    (76, 1),
    (80, 0),
  ];

  /// The tracking at [size] points, in points. Between two listed sizes the
  /// tracking in ems runs in a straight line from one to the other; below
  /// the smallest it is the smallest's, and above the largest it is the
  /// largest's, none.
  static double at(double size) {
    final (least, leastEms) = table.first;

    if (size <= least) {
      return leastEms / 1000 * size;
    }

    for (final (index, (upper, upperEms)) in table.indexed.skip(1)) {
      if (size <= upper) {
        final (lower, lowerEms) = table[index - 1];
        final ems =
            lowerEms + (upperEms - lowerEms) * (size - lower) / (upper - lower);

        return ems / 1000 * size;
      }
    }

    return table.last.$2 / 1000 * size;
  }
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

  /// The room kept between a field brought into view above the keyboard and
  /// the edge of what is visible, where there is room for it.
  static const double revealMargin = 16;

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

/// The way back above a change screen's heading. `.hp-back`
abstract final class SheetBack {
  /// `.hp-back{gap:6px}`
  static const double gap = 6;

  /// `.hp-back{margin-bottom:18px}`
  static const double marginBottom = 18;

  /// `.hp-back{font-size:14px}`
  static const double fontSize = 14;

  /// `.hp-back svg{width:16px}`
  static const double iconSize = 16;
}

/// The tabs between sibling screens, beyond what the theme's `tabs` sizes.
/// `.hp-tabs`, `.hp-tab`
abstract final class SheetTabs {
  /// `.hp-tabs+.hp-slot{margin-top:24px}`: the alert under the tabs.
  static const double alertGap = 24;

  /// `.hp-tab{gap:8px}`
  static const double iconGap = 8;

  /// `.hp-tab{padding:6px 12px}`
  static const double paddingBlock = 6;

  /// `.hp-tab{padding:6px 12px}`
  static const double paddingInline = 12;

  /// `.hp-tab svg{width:16px}`
  static const double iconSize = 16;

  /// `.hp-tab[aria-current="page"]{box-shadow:0 1px 2px rgba(0,0,0,.08)}`
  static const double shadowY = 1;

  /// The current tab's shadow's blur.
  static const double shadowBlur = 2;

  /// The current tab's shadow's opacity.
  static const double shadowOpacity = 0.08;
}

/// A titled section of a settings screen. `.hp-section`
abstract final class SheetSection {
  /// `.hp-section{margin-top:24px}`
  static const double marginTop = 24;

  /// `.hp-section{gap:8px}`
  static const double gap = 8;

  /// `.hp-section__head h2{gap:8px}`
  static const double titleGap = 8;

  /// `.hp-section__head h2{font-size:13px;font-weight:700}`
  static const double titleFontSize = 13;

  /// `.hp-section__head h2 svg{width:15px}`
  static const double iconSize = 15;

  /// `.hp-section__detail{font-size:12px}`
  static const double detailFontSize = 12;

  /// `.hp-section__detail{line-height:1.5}`
  static const double detailLineHeight = 1.5;

  /// `.hp-section__detail{margin-top:4px}`
  static const double detailGap = 4;

  /// `.hp-section__detail--inset{padding-inline-start:23px}`: in line with
  /// the title past its icon.
  static const double detailInset = 23;
}

/// A pill beside a title. `.hp-badge`
abstract final class SheetBadge {
  /// `.hp-badge{font-size:12px;font-weight:600}`
  static const double fontSize = 12;

  /// `.hp-badge{padding:1px 8px}`
  static const double paddingBlock = 1;

  /// `.hp-badge{padding:1px 8px}`
  static const double paddingInline = 8;
}

/// Rows in one bordered list. `.hp-rows`, `.hp-row`, `.hp-rows__foot`
abstract final class SheetRows {
  /// `.hp-row{gap:8px 13px}`
  static const double rowGap = 8;

  /// `.hp-row{gap:8px 13px}`
  static const double columnGap = 13;

  /// `.hp-row{padding:12px 14px 12px 16px}`
  static const double paddingBlock = 12;

  /// `.hp-row{padding:12px 14px 12px 16px}`
  static const double paddingTrailing = 14;

  /// `.hp-row{padding:12px 14px 12px 16px}`
  static const double paddingLeading = 16;

  /// `.hp-row__icon{width:34px;height:34px}`
  static const double iconSize = 34;

  /// `.hp-row__icon svg{width:17px}`
  static const double iconGlyph = 17;

  /// `.hp-row__title{gap:8px}`
  static const double titleGap = 8;

  /// `.hp-row__title{font-size:13.5px;font-weight:600}`
  static const double titleFontSize = 13.5;

  /// `.hp-row__detail{margin-top:3px}`
  static const double detailGap = 3;

  /// `.hp-row__detail{font-size:11.5px}`
  static const double detailFontSize = 11.5;

  /// `.hp-row__detail{line-height:1.45}`
  static const double detailLineHeight = 1.45;

  /// `.hp-row__link{padding:6px 8px}`
  static const double linkPaddingBlock = 6;

  /// `.hp-row__link{padding:6px 8px}`
  static const double linkPaddingInline = 8;

  /// `.hp-row__link{font-size:13.5px;font-weight:600}`
  static const double linkFontSize = 13.5;

  /// `.hp-menu__toggle{width:32px;height:32px}`
  static const double menuSize = 32;

  /// `.hp-menu__toggle svg{width:18px}`
  static const double menuGlyph = 18;

  /// `.hp-rows__foot{gap:8px 12px}`
  static const double footRowGap = 8;

  /// `.hp-rows__foot{gap:8px 12px}`
  static const double footColumnGap = 12;

  /// `.hp-rows__foot{min-height:52px}`
  static const double footMinHeight = 52;

  /// `.hp-rows__foot{padding:9px 12px 9px 16px}`
  static const double footPaddingBlock = 9;

  /// `.hp-rows__foot{padding:9px 12px 9px 16px}`
  static const double footPaddingTrailing = 12;

  /// `.hp-rows__foot{padding:9px 12px 9px 16px}`
  static const double footPaddingLeading = 16;

  /// `@media (max-width:479px){.hp-rows__foot{padding:10px 12px}}`
  static const double narrowFootPaddingBlock = 10;

  /// `@media (max-width:479px){.hp-rows__foot{padding:10px 12px}}`
  static const double narrowFootPaddingInline = 12;

  /// `.hp-rows__foot{background:color-mix(in srgb,var(--_hp-surface-2)
  /// 55%,var(--_hp-surface))}`
  static const double footPanelShare = 0.55;

  /// `.hp-rows__note{font-size:12px}`
  static const double noteFontSize = 12;

  /// `.hp-rows__note{line-height:1.5}`
  static const double noteLineHeight = 1.5;

  /// `.hp-rows__actions{gap:8px}`
  static const double actionsGap = 8;

  /// `@media (max-width:479px)`: under it the note hides and the actions run
  /// the full width.
  static const double narrowBelow = 480;
}

/// A small button: a row's, a section's, the save bar's.
/// `.hp-button--small`
abstract final class SheetSmallButton {
  /// `.hp-button--small{min-height:36px}`
  static const double minHeight = 36;

  /// `.hp-button--small{padding:6px 13px}`
  static const double paddingBlock = 6;

  /// `.hp-button--small{padding:6px 13px}`
  static const double paddingInline = 13;

  /// `.hp-button--small{font-size:14px}`
  static const double fontSize = 14;
}

/// An empty list's placeholder. `.hp-empty`
abstract final class SheetEmptyState {
  /// `.hp-empty{gap:6px}`
  static const double gap = 6;

  /// `.hp-empty{padding:28px 16px}`
  static const double paddingBlock = 28;

  /// `.hp-empty{padding:28px 16px}`
  static const double paddingInline = 16;

  /// `.hp-empty__icon{width:40px;height:40px}`
  static const double iconSize = 40;

  /// `.hp-empty__icon svg{width:18px}`
  static const double iconGlyph = 18;

  /// `.hp-empty__icon{margin-bottom:4px}`
  static const double iconGap = 4;

  /// `.hp-empty__title{font-size:13.5px;font-weight:600}`
  static const double titleFontSize = 13.5;

  /// `.hp-empty__detail{max-width:24rem}`
  static const double detailMaxWidth = 384;

  /// `.hp-empty__detail{font-size:12px}`
  static const double detailFontSize = 12;

  /// `.hp-empty__detail{line-height:1.5}`
  static const double detailLineHeight = 1.5;

  /// `.hp-empty__actions{margin-top:8px}`
  static const double actionsGap = 8;
}

/// The foot of a form that saves several fields at once. `.hp-save-bar`
abstract final class SheetSaveBar {
  /// `.hp-save-bar{gap:8px 12px}`
  static const double rowGap = 8;

  /// `.hp-save-bar{gap:8px 12px}`
  static const double columnGap = 12;

  /// `.hp-save-bar{margin-top:24px}`
  static const double marginTop = 24;

  /// `.hp-save-bar{min-height:54px}`
  static const double minHeight = 54;

  /// `.hp-save-bar{padding:9px 12px 9px 16px}`
  static const double paddingBlock = 9;

  /// `.hp-save-bar{padding:9px 12px 9px 16px}`
  static const double paddingTrailing = 12;

  /// `.hp-save-bar{padding:9px 12px 9px 16px}`
  static const double paddingLeading = 16;

  /// `.hp-save-bar{font-size:14px}`
  static const double fontSize = 14;

  /// While there are changes to save, the bar is pinned this far above the
  /// foot of the room the page shows, when its place in the form is below it.
  static const double pinGap = 8;

  /// The most of the room the pinned bar takes: on less, it stays in its
  /// place.
  static const double pinMaxShare = 0.5;

  /// `.hp-save-bar__note{gap:8px}`
  static const double noteGap = 8;

  /// `.hp-save-bar__note svg{width:17px}`
  static const double iconSize = 17;

  /// `.hp-save-bar--unsaved .hp-save-bar__note::before{width:8px;height:8px}`
  static const double dotSize = 8;

  /// `.hp-save-bar__actions{gap:8px}`
  static const double actionsGap = 8;

  /// `@media(max-width:420px){.hp-save-bar__actions{width:100%}}`
  static const double fullWidthBelow = 421;
}

/// Controls under a legend, in a bordered panel. `.hp-fieldset`
abstract final class SheetFieldset {
  /// `.hp-fieldset{padding:16px}`
  static const double padding = 16;

  /// `.hp-fieldset{gap:14px}`
  static const double gap = 14;

  /// `.hp-fieldset legend{font-weight:650;font-size:14.5px}`
  static const double legendFontSize = 14.5;

  /// `.hp-fieldset legend{padding:0 6px;margin-inline-start:-6px}`: the
  /// legend stands in the top border, which breaks for it.
  static const double legendPadding = 6;
}

/// Several choices under one name. `.hp-choices`, `.hp-check`
abstract final class SheetRadios {
  /// `.hp-choices{gap:10px}`
  static const double gap = 10;

  /// `.hp-check{gap:10px}`
  static const double itemGap = 10;

  /// `.hp-check{font-size:14.5px}`
  static const double fontSize = 14.5;

  /// `.hp-check input{width:18px;height:18px}`
  static const double size = 18;

  /// `.hp-check input{margin-top:2px}`
  static const double lift = 2;

  /// The browser's own radio button, drawn as `accent-color` paints it: a
  /// ring, with a dot in the link color when chosen. No rule sizes the dot;
  /// it is half the button, as the platforms' own radio buttons draw it.
  static const double dotShare = 0.5;
}

/// A large choice that leads onward. `.hp-choice`
abstract final class SheetChoice {
  /// `.hp-choice{gap:14px}`
  static const double gap = 14;

  /// `.hp-choice{padding:16px}`
  static const double padding = 16;

  /// `.hp-choice__icon{width:38px;height:38px}`
  static const double iconSize = 38;

  /// `.hp-choice__icon svg{width:19px}`
  static const double iconGlyph = 19;

  /// `.hp-choice__detail{font-size:14px}`
  static const double detailFontSize = 14;

  /// `.hp-choice__detail{margin-top:2px}`
  static const double detailGap = 2;

  /// `.hp-choice__chevron{width:18px;height:18px}`
  static const double chevronSize = 18;

  /// `.hp-choice__chevron{margin-top:10px}`
  static const double chevronLift = 10;
}

/// The line under a field the person may not change. `.hp-locked`
abstract final class SheetLocked {
  /// `.hp-locked{gap:6px}`
  static const double gap = 6;

  /// `.hp-locked svg{width:15px}`
  static const double iconSize = 15;

  /// `.hp-locked svg{margin-top:2px}`
  static const double iconLift = 2;

  /// `.hp-check-wrap .hp-locked{padding-inline-start:28px}`
  static const double checkboxInset = 28;
}
