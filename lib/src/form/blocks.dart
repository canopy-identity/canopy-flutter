import 'fields.dart';
import 'form_action.dart';
import 'form_value.dart';
import 'screen_content.dart';
import 'words.dart';

/// One thing a screen draws.
sealed class Block extends FormValue {
  const Block();
}

/// A text field; [code] sets it in the code font, for a field that takes a
/// code.
final class FieldBlock extends Block {
  /// A field with these parts.
  const FieldBlock({
    required this.key,
    required this.role,
    required this.label,
    this.placeholder,
    this.hint,
    this.note,
    this.error,
    this.optional,
    this.readOnly = false,
    this.disabled = false,
    this.maxLength,
    this.reveal,
    this.under,
    this.submit,
    required this.accessibilityLabel,
    this.accessibilityHint,
    this.code = false,
  });

  /// What the field holds.
  final FieldKey key;

  /// What it takes: its keyboard, its autofill, whether it is hidden.
  final FieldRole role;

  /// The label above it.
  final String label;

  /// What it shows while empty.
  final String? placeholder;

  /// The line under the label that explains it.
  final String? hint;

  /// The line under the field, such as the password policy.
  final String? note;

  /// Why it was refused, drawn beside it.
  final String? error;

  /// The word that marks it optional, when it is.
  final String? optional;

  /// Shown and not changed.
  final bool readOnly;

  /// Not changed while a request is out.
  final bool disabled;

  /// The most characters it takes.
  final int? maxLength;

  /// The Show and Hide control of a hidden field.
  final RevealControl? reveal;

  /// The link drawn under the field, such as "Forgot password?".
  final LinkBlock? under;

  /// The action the keyboard's return key runs, and whose checks this field
  /// takes part in.
  final FormAction? submit;

  /// What a screen reader calls it.
  final String accessibilityLabel;

  /// What a screen reader says after its name: its error and its lines.
  final String? accessibilityHint;

  /// Set in the code font: the field takes a code.
  final bool code;

  /// This field, with the parts given changed.
  FieldBlock copyWith({
    Object? error = unset,
    Object? accessibilityHint = unset,
  }) => FieldBlock(
    key: key,
    role: role,
    label: label,
    placeholder: placeholder,
    hint: hint,
    note: note,
    error: kept(error, this.error),
    optional: optional,
    readOnly: readOnly,
    disabled: disabled,
    maxLength: maxLength,
    reveal: reveal,
    under: under,
    submit: submit,
    accessibilityLabel: accessibilityLabel,
    accessibilityHint: kept(accessibilityHint, this.accessibilityHint),
    code: code,
  );

  @override
  List<Object?> get props => [
    key,
    role,
    label,
    placeholder,
    hint,
    note,
    error,
    optional,
    readOnly,
    disabled,
    maxLength,
    reveal,
    under,
    submit,
    accessibilityLabel,
    accessibilityHint,
    code,
  ];
}

/// How a button is drawn.
enum FormButtonStyle {
  /// Filled in the accent.
  primary,

  /// Outlined.
  secondary,

  /// A passkey or provider button, led by its mark.
  social,
}

/// The mark a passkey or provider button leads with.
enum ProviderMark {
  /// A passkey.
  passkey,

  /// Google's.
  google,

  /// GitHub's.
  github,

  /// Microsoft's.
  microsoft,

  /// Apple's.
  apple,

  /// Any other provider's: a generic mark.
  generic,
}

/// A button.
final class ButtonBlock extends Block {
  /// A button with these parts.
  const ButtonBlock({
    required this.label,
    required this.action,
    required this.style,
    required this.isMain,
    this.mark,
    this.icon,
    this.busy = false,
    this.busyLabel,
    this.disabled = false,
    this.doneLabel,
    required this.accessibilityLabel,
  });

  /// What it says.
  final String label;

  /// What it does.
  final FormAction action;

  /// How it is drawn.
  final FormButtonStyle style;

  /// The screen's main action, which fills the card's width.
  final bool isMain;

  /// The provider mark it leads with.
  final ProviderMark? mark;

  /// The icon before the label, such as on Sign out.
  final FormIcon? icon;

  /// Its request is out: it shows a spinner.
  final bool busy;

  /// What it says while it is busy, beyond its spinner.
  final String? busyLabel;

  /// Not pressable: a request is out.
  final bool disabled;

  /// What it says for a moment after it did its work, such as Copied.
  final String? doneLabel;

  /// What a screen reader calls it.
  final String accessibilityLabel;

  /// This button saying [doneLabel] once it did its work.
  ButtonBlock withDoneLabel(String doneLabel) => ButtonBlock(
    label: label,
    action: action,
    style: style,
    isMain: isMain,
    mark: mark,
    icon: icon,
    busy: busy,
    busyLabel: busyLabel,
    disabled: disabled,
    doneLabel: doneLabel,
    accessibilityLabel: accessibilityLabel,
  );

  @override
  List<Object?> get props => [
    label,
    action,
    style,
    isMain,
    mark,
    icon,
    busy,
    busyLabel,
    disabled,
    doneLabel,
    accessibilityLabel,
  ];
}

/// A link that runs an action in the form.
class LinkBlock extends FormValue {
  /// A link with these parts.
  const LinkBlock({
    required this.label,
    required this.action,
    this.back = false,
    required this.accessibilityLabel,
  });

  /// What it says.
  final String label;

  /// What it does.
  final FormAction action;

  /// It leads back: drawn with the back arrow.
  final bool back;

  /// What a screen reader calls it.
  final String accessibilityLabel;

  @override
  List<Object?> get props => [label, action, back, accessibilityLabel];
}

/// Links in a row.
final class LinksBlock extends Block {
  /// The [links].
  const LinksBlock(this.links);

  /// The links, in order.
  final List<LinkBlock> links;

  @override
  List<Object?> get props => [links];
}

/// The "or" between two ways in.
final class DividerBlock extends Block {
  /// A divider saying [text].
  const DividerBlock(this.text);

  /// The word on it.
  final String text;

  @override
  List<Object?> get props => [text];
}

/// The passkey and provider buttons, read as one group.
final class ProvidersBlock extends Block {
  /// The [buttons], called [accessibilityLabel].
  const ProvidersBlock(this.buttons, this.accessibilityLabel);

  /// The buttons, in order.
  final List<ButtonBlock> buttons;

  /// What a screen reader calls the group.
  final String accessibilityLabel;

  @override
  List<Object?> get props => [buttons, accessibilityLabel];
}

/// A line of text with a link at its end.
final class FootnoteBlock extends Block {
  /// [text], then [link].
  const FootnoteBlock(this.text, this.link);

  /// The line.
  final String text;

  /// The link at its end.
  final LinkBlock link;

  @override
  List<Object?> get props => [text, link];
}

/// A paragraph of text.
final class ParagraphBlock extends Block {
  /// A paragraph saying [text].
  const ParagraphBlock(this.text);

  /// What it says.
  final String text;

  @override
  List<Object?> get props => [text];
}

/// One row of a [SummaryBlock].
class SummaryItem extends FormValue {
  /// [term] and its [value].
  const SummaryItem(this.term, this.value);

  /// The label.
  final String term;

  /// The value.
  final String value;

  @override
  List<Object?> get props => [term, value];
}

/// Read-only label and value rows, such as what an invitation offers.
final class SummaryBlock extends Block {
  /// The [items], called [accessibilityLabel].
  const SummaryBlock(this.items, this.accessibilityLabel);

  /// The rows, in order.
  final List<SummaryItem> items;

  /// What a screen reader calls the list.
  final String accessibilityLabel;

  @override
  List<Object?> get props => [items, accessibilityLabel];
}

/// Who is signed in, as a boxed line.
final class WhoLineBlock extends Block {
  /// [text] after [icon].
  const WhoLineBlock(this.text, this.icon, {required this.ok, this.link});

  /// The line.
  final String text;

  /// The icon before it.
  final FormIcon icon;

  /// The right person, in the success tone.
  final bool ok;

  /// The link at the end of the line, such as Sign out.
  final LinkBlock? link;

  @override
  List<Object?> get props => [text, icon, ok, link];
}

/// A statement the reader agrees to by acting.
final class ConsentBlock extends Block {
  /// A statement saying [text].
  const ConsentBlock(this.text);

  /// What it says.
  final String text;

  @override
  List<Object?> get props => [text];
}

/// One refused field in an [ErrorSummaryBlock].
class ErrorSummaryItem extends FormValue {
  /// [text], which moves focus to [field].
  const ErrorSummaryItem(this.text, this.field);

  /// The field's name.
  final String text;

  /// The field it moves focus to.
  final FieldKey field;

  @override
  List<Object?> get props => [text, field];
}

/// The list of refused fields above a form, when more than one is: each moves
/// focus to its field.
final class ErrorSummaryBlock extends Block {
  /// [items] under [title].
  const ErrorSummaryBlock(this.title, this.items);

  /// The list's title.
  final String title;

  /// The refused fields, in the form's order.
  final List<ErrorSummaryItem> items;

  @override
  List<Object?> get props => [title, items];
}

/// A choice in a dropdown.
class ChoiceOption extends FormValue {
  /// [value], shown as [label].
  const ChoiceOption(this.value, this.label);

  /// What is sent.
  final String value;

  /// What is shown.
  final String label;

  @override
  List<Object?> get props => [value, label];
}

/// The control a [SignupFieldBlock] is drawn as: a [PlainControl], or a
/// [DropdownControl].
sealed class SignupControl {}

/// The controls with nothing of their own.
enum PlainControl implements SignupControl {
  /// One line of text.
  text,

  /// Several lines of text.
  longText,

  /// A number.
  number,

  /// A box to tick.
  checkbox,
}

/// A dropdown of [choices].
final class DropdownControl extends FormValue implements SignupControl {
  /// [choices], showing [placeholder] while none is chosen.
  const DropdownControl(this.choices, this.placeholder);

  /// The choices, in order.
  final List<ChoiceOption> choices;

  /// What it shows while none is chosen.
  final String placeholder;

  @override
  List<Object?> get props => [choices, placeholder];
}

/// One of the Environment's sign-up fields, a name it asks for, or a box to
/// tick.
final class SignupFieldBlock extends Block {
  /// A field with these parts.
  const SignupFieldBlock({
    required this.key,
    required this.role,
    required this.control,
    required this.label,
    this.hint,
    this.note,
    this.error,
    this.optional,
    required this.required,
    this.disabled = false,
    this.count,
    this.submit,
    required this.accessibilityLabel,
    this.accessibilityHint,
  });

  /// What the field holds.
  final FieldKey key;

  /// What it takes.
  final FieldRole role;

  /// The control it is drawn as.
  final SignupControl control;

  /// The label; a checkbox's may hold `[words](https://address)` links.
  final String label;

  /// The line under the label that explains it.
  final String? hint;

  /// The line under the field, such as a number's range.
  final String? note;

  /// Why it was refused, drawn beside it.
  final String? error;

  /// The word that marks it optional, when it is.
  final String? optional;

  /// It must be answered.
  final bool required;

  /// Not changed while a request is out.
  final bool disabled;

  /// The most characters it takes, which it counts.
  final CharacterCount? count;

  /// What Return does on this field: the action of the form it is in.
  final FormAction? submit;

  /// What a screen reader calls it.
  final String accessibilityLabel;

  /// What a screen reader says after its name: its error and its lines.
  final String? accessibilityHint;

  /// This field, with the parts given changed.
  SignupFieldBlock copyWith({
    FieldRole? role,
    SignupControl? control,
    Object? note = unset,
    Object? error = unset,
    Object? count = unset,
    String? accessibilityLabel,
    Object? accessibilityHint = unset,
  }) => SignupFieldBlock(
    key: key,
    role: role ?? this.role,
    control: control ?? this.control,
    label: label,
    hint: hint,
    note: kept(note, this.note),
    error: kept(error, this.error),
    optional: optional,
    required: required,
    disabled: disabled,
    count: kept(count, this.count),
    submit: submit,
    accessibilityLabel: accessibilityLabel ?? this.accessibilityLabel,
    accessibilityHint: kept(accessibilityHint, this.accessibilityHint),
  );

  @override
  List<Object?> get props => [
    key,
    role,
    control,
    label,
    hint,
    note,
    error,
    optional,
    required,
    disabled,
    count,
    submit,
    accessibilityLabel,
    accessibilityHint,
  ];
}

/// Two fields side by side, such as first and last name.
final class PairBlock extends Block {
  /// [start] beside [end].
  const PairBlock(this.start, this.end);

  /// The field at the start.
  final SignupFieldBlock start;

  /// The field at the end.
  final SignupFieldBlock end;

  @override
  List<Object?> get props => [start, end];
}

/// Buttons of equal weight side by side, such as Copy and Save or share.
final class ActionsBlock extends Block {
  /// The [buttons].
  const ActionsBlock(this.buttons);

  /// The buttons, in order.
  final List<ButtonBlock> buttons;

  @override
  List<Object?> get props => [buttons];
}

/// One way to answer a challenge or set up a factor, among several.
class MethodRow extends FormValue {
  /// A row with these parts.
  const MethodRow({
    required this.title,
    required this.detail,
    required this.icon,
    required this.selected,
    required this.action,
  });

  /// The way's name.
  final String title;

  /// The line under it.
  final String detail;

  /// The icon before it.
  final FormIcon icon;

  /// The way shown now.
  final bool selected;

  /// What choosing it does.
  final FormAction action;

  @override
  List<Object?> get props => [title, detail, icon, selected, action];
}

/// The ways to answer a challenge or set up a factor, as one group.
final class MethodRowsBlock extends Block {
  /// The [rows], called [accessibilityLabel].
  const MethodRowsBlock(this.rows, this.accessibilityLabel);

  /// The rows, in order.
  final List<MethodRow> rows;

  /// What a screen reader calls the group.
  final String accessibilityLabel;

  @override
  List<Object?> get props => [rows, accessibilityLabel];
}

/// A value shown in full with a Copy control.
final class CopyBoxBlock extends Block {
  /// [value], with a control saying [copy], then [copied].
  const CopyBoxBlock(this.value, this.copy, this.copied, [this.label]);

  /// The value.
  final String value;

  /// What the Copy control says.
  final String copy;

  /// What it says for a moment once copied.
  final String copied;

  /// The line that names the value above it, if any.
  final String? label;

  @override
  List<Object?> get props => [value, copy, copied, label];
}

/// Codes shown in a grid, such as recovery codes.
final class CodeGridBlock extends Block {
  /// The [codes], called [accessibilityLabel].
  const CodeGridBlock(this.codes, this.accessibilityLabel);

  /// The codes, in order.
  final List<String> codes;

  /// What a screen reader calls the grid.
  final String accessibilityLabel;

  @override
  List<Object?> get props => [codes, accessibilityLabel];
}

/// Blocks that belong together inside a form, as one numbered step: closer to
/// each other than to the blocks around them, and below a rule when another
/// group comes before.
final class GroupBlock extends Block {
  /// The [blocks], [ruled] when another group stands before.
  const GroupBlock(this.blocks, {required this.ruled});

  /// What the group holds.
  final List<Block> blocks;

  /// Another group stands right before this one.
  final bool ruled;

  @override
  List<Object?> get props => [blocks, ruled];
}

/// A numbered step's heading ("1 Add").
final class StepBlock extends Block {
  /// Step [number], called [title].
  const StepBlock(this.number, this.title);

  /// The step's number.
  final int number;

  /// The step's name.
  final String title;

  @override
  List<Object?> get props => [number, title];
}

/// A message inside the form rather than in the screen's alert slot.
final class NoticeBlock extends Block {
  /// A notice of [message].
  const NoticeBlock(this.message);

  /// What it says, and its tone.
  final FormMessage message;

  @override
  List<Object?> get props => [message];
}

/// A part that opens and closes.
final class DisclosureBlock extends Block {
  /// A part with these parts.
  const DisclosureBlock({
    required this.title,
    required this.isOpen,
    required this.toggle,
    required this.blocks,
  });

  /// What it is called.
  final String title;

  /// It is open: [blocks] are drawn.
  final bool isOpen;

  /// What opens and closes it.
  final FormAction toggle;

  /// What it holds.
  final List<Block> blocks;

  /// This part holding [blocks] instead.
  DisclosureBlock withBlocks(List<Block> blocks) => DisclosureBlock(
    title: title,
    isOpen: isOpen,
    toggle: toggle,
    blocks: blocks,
  );

  @override
  List<Object?> get props => [title, isOpen, toggle, blocks];
}
