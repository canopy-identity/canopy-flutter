import 'blocks.dart';
import 'fields.dart';
import 'footer.dart';
import 'form_action.dart';
import 'form_value.dart';
import 'words.dart';

/// An icon the form draws, from the web form's set.
enum FormIcon {
  /// Something went wrong.
  error,

  /// Something worked.
  success,

  /// Something to heed.
  warning,

  /// A security key or passkey.
  key,

  /// The way back.
  back,

  /// An email.
  mail,

  /// Locked or spent.
  lock,

  /// Expired.
  clock,

  /// A person.
  user,

  /// Single sign-on.
  sso,

  /// Signing out.
  signOut,

  /// The authenticator app on a phone.
  phone,

  /// Copying.
  copy,

  /// Saving or sharing, as the system's share control shows it.
  share,

  /// Security.
  shield,

  /// No longer trusted.
  shieldOff,

  /// A computer.
  laptop,

  /// A device nothing is known about.
  question,

  /// Recovery codes.
  codes,

  /// Adding something.
  plus,

  /// A row's menu.
  more,
}

/// The tone of a [ScreenMark].
enum MarkTone {
  /// Muted, for something that can no longer be used.
  quiet,

  /// The success tone.
  success,
}

/// The mark above a heading.
class ScreenMark extends FormValue {
  /// [icon], in [tone] when it has one.
  const ScreenMark(this.icon, [this.tone]);

  /// The icon.
  final FormIcon icon;

  /// Its tone, or the plain one.
  final MarkTone? tone;

  @override
  List<Object?> get props => [icon, tone];
}

/// Where a [ProgressStep] stands.
enum ProgressStatus {
  /// Finished.
  done,

  /// The screen shown.
  current,

  /// Still to come.
  upcoming,
}

/// One step's name and where it stands.
class ProgressStep extends FormValue {
  /// [title], standing at [status], heard as [accessibilityLabel].
  const ProgressStep(this.title, this.status, this.accessibilityLabel);

  /// The step's name.
  final String title;

  /// Where it stands.
  final ProgressStatus status;

  /// The name a screen reader hears: a finished step says it is done.
  final String accessibilityLabel;

  @override
  List<Object?> get props => [title, status, accessibilityLabel];
}

/// Where the person is in a run of steps.
class StepProgress extends FormValue {
  /// The [steps], counted as [count].
  const StepProgress({
    required this.steps,
    required this.count,
    required this.accessibilityLabel,
  });

  /// The steps, in order.
  final List<ProgressStep> steps;

  /// The count shown beside the bar ("Step 2 of 3").
  final String count;

  /// What a screen reader calls the indicator ("Progress").
  final String accessibilityLabel;

  @override
  List<Object?> get props => [steps, count, accessibilityLabel];
}

/// What takes focus when a screen is drawn.
sealed class FocusTarget extends FormValue {
  const FocusTarget();
}

/// The field [key] takes focus.
final class FieldFocus extends FocusTarget {
  /// Focus on [key].
  const FieldFocus(this.key);

  /// The field.
  final FieldKey key;

  @override
  List<Object?> get props => [key];

  @override
  String toString() => 'FieldFocus($key)';
}

/// The button that runs [action] takes focus.
final class ButtonFocus extends FocusTarget {
  /// Focus on the button for [action].
  const ButtonFocus(this.action);

  /// The button's action.
  final FormAction action;

  @override
  List<Object?> get props => [action];

  @override
  String toString() => 'ButtonFocus($action)';
}

/// The list of refused fields takes focus.
final class ErrorSummaryFocus extends FocusTarget {
  /// Focus on the list of refused fields.
  const ErrorSummaryFocus();

  @override
  List<Object?> get props => const [];

  @override
  String toString() => 'ErrorSummaryFocus()';
}

/// One screen as the views draw it: what the describers make of the state,
/// the configuration, the words and what has been typed. Pure data, so a test
/// reads a screen without drawing it.
class ScreenContent extends FormValue {
  /// A screen with these parts.
  const ScreenContent({
    required this.heading,
    this.subtitle,
    this.context,
    this.mark,
    this.alert,
    this.progress,
    this.focus,
    this.sections = const [],
    this.cancel,
    this.footer,
    this.back,
    this.tabs,
    this.wide = false,
    this.sectionsOnCard = false,
  });

  /// The heading, or `null` for a screen with none (a failed load).
  final String? heading;

  /// The line under the heading.
  final String? subtitle;

  /// The line above the heading, such as what an invitation is to.
  final String? context;

  /// The mark above the heading.
  final ScreenMark? mark;

  /// The message in the alert slot under the heading.
  final FormMessage? alert;

  /// The step indicator above the heading.
  final StepProgress? progress;

  /// What takes focus when the screen is drawn.
  final FocusTarget? focus;

  /// The screen's parts, each a column of blocks, with the theme's body gap
  /// between them.
  final List<List<Block>> sections;

  /// The Cancel control, when the app asked for one.
  final LinkBlock? cancel;

  /// What is drawn under the card.
  final FormFooter? footer;

  /// The way back above the heading, such as "Back to Security settings".
  final LinkBlock? back;

  /// What stands between the heading and the alert: the tabs between sibling
  /// screens.
  final TabsBlock? tabs;

  /// Drawn in the wider column, its head set at the start, as a settings
  /// screen is.
  final bool wide;

  /// The sections stand on the card as the settings screens' do, a section's
  /// top margin apart, rather than spaced as one form's body.
  final bool sectionsOnCard;

  /// The parts drawn, with Cancel as a part of its own under them.
  List<List<Block>> get drawnSections => [
    for (final section in sections)
      if (section.isNotEmpty) section,
    if (cancel case final cancel?)
      [
        LinksBlock([cancel]),
      ],
  ];

  /// Every block on the screen, those inside a disclosure and both halves of
  /// a pair included.
  List<Block> get blocks => flattened([for (final s in sections) ...s]);

  /// What the screen's way back runs, the link drawn with the back arrow: the
  /// one above the heading, else one among the blocks. `null` when the screen
  /// has none; Cancel is never one.
  FormAction? get backAction =>
      (back ??
              [
                for (final block in blocks)
                  if (block is LinksBlock) ...block.links,
              ].where((link) => link.back).firstOrNull)
          ?.action;

  /// [blocks] with what each holds laid out beside it: a disclosure and what
  /// it holds, what a group, a section, a fieldset or a body holds, and both
  /// halves of a pair.
  static List<Block> flattened(List<Block> blocks) => [
    for (final block in blocks)
      ...switch (block) {
        DisclosureBlock() => [block, ...flattened(block.blocks)],
        // A group only spaces what it holds.
        GroupBlock() => flattened(block.blocks),
        SectionBlock() => flattened(block.blocks),
        FieldsetBlock() => flattened(block.blocks),
        BodyBlock() => flattened(block.blocks),
        PairBlock() => [block.start, block.end],
        _ => [block],
      },
  ];

  /// This screen, with the parts given changed.
  ScreenContent copyWith({
    Object? alert = unset,
    Object? focus = unset,
    List<List<Block>>? sections,
    Object? cancel = unset,
    Object? footer = unset,
  }) => ScreenContent(
    heading: heading,
    subtitle: subtitle,
    context: context,
    mark: mark,
    alert: kept(alert, this.alert),
    progress: progress,
    focus: kept(focus, this.focus),
    sections: sections ?? this.sections,
    cancel: kept(cancel, this.cancel),
    footer: kept(footer, this.footer),
    back: back,
    tabs: tabs,
    wide: wide,
    sectionsOnCard: sectionsOnCard,
  );

  @override
  List<Object?> get props => [
    heading,
    subtitle,
    context,
    mark,
    alert,
    progress,
    focus,
    sections,
    cancel,
    footer,
    back,
    tabs,
    wide,
    sectionsOnCard,
  ];
}
