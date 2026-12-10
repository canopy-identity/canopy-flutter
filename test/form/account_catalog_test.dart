import 'dart:io';

import 'package:canopy_flutter/src/form/blocks.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/footer.dart';
import 'package:canopy_flutter/src/form/form_action.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/account_catalog.dart';

/// The account form's catalog states: each named as the other phones'
/// catalogs name it, in their groups, and each screen described as values
/// (its head, alert, focus and every block with the words that matter). The
/// descriptions are the Android form's own (`account-catalog.txt`, copied
/// from `canopy-android`), so a state whose screen differs from Android's in
/// any of them fails here.
void main() {
  final entries = AccountCatalogStates().build();

  test('the groups are the other phones\' groups, in order', () {
    expect(
      {for (final entry in entries) entry.id.split('/').first}.toList(),
      AccountCatalogStates.groups,
    );
  });

  test('every state is named as its state reads', () {
    for (final entry in entries) {
      final name = accountStateName(entry.state);

      expect(
        entry.id == name || entry.id.startsWith('$name~'),
        isTrue,
        reason: '${entry.id} is not $name',
      );
    }
  });

  test('no two states share a name', () {
    final ids = [for (final entry in entries) entry.id];
    final repeated = {
      for (final id in ids)
        if (ids.where((it) => it == id).length > 1) id,
    };

    expect(repeated, isEmpty);
  });

  test('every state has a heading in the account words', () {
    for (final entry in entries) {
      final content = entry.content();

      expect(content.heading, isNotNull, reason: entry.id);
      expect(
        content.heading?.startsWith('authHosted.') ?? false,
        isFalse,
        reason: entry.id,
      );
      expect(describe(content), isNot(contains('authHosted.')));
    }
  });

  test('no sentence keeps a placeholder', () {
    for (final entry in entries) {
      expect(entry.state.alert?.text ?? '', isNot(contains('{{')));
      expect(describe(entry.content()), isNot(contains('{{')));
    }
  });

  test('every state is described as the Android form draws it', () {
    final described = {
      for (final entry in entries) entry.id: describe(entry.content()),
    };
    final held = _expected();

    expect(
      described.keys.toSet().difference(held.keys.toSet()),
      isEmpty,
      reason: 'states with no description',
    );
    expect(
      held.keys.toSet().difference(described.keys.toSet()),
      isEmpty,
      reason: 'descriptions of no state',
    );

    for (final MapEntry(key: id, value: text) in described.entries) {
      expect(text, held[id], reason: id);
    }
  });

  test('the failed loads say so in the words, and in English without', () {
    final loads = AccountCatalogStates.loads(
      AccountSamples.words,
      FormFooter.of(AccountSamples.config().branding, AccountSamples.words),
    );

    expect(
      [for (final (id, _) in loads) id],
      ['load/account-failed', 'load/account-failed-plain'],
    );
    expect(loads.last.$2.message, 'Something went wrong. Please try again.');

    for (final (id, failure) in loads) {
      expect(failure.content(showsCancel: false).cancel, isNull, reason: id);
    }
  });
}

Map<String, String> _expected() {
  final text = File('test/resources/account-catalog.txt').readAsStringSync();
  final held = <String, String>{};

  for (final raw in text.split('\n== ')) {
    final chunk = raw.startsWith('== ') ? raw.substring(3) : raw;

    if (chunk.trim().isEmpty) {
      continue;
    }

    final newline = chunk.indexOf('\n');

    held[chunk.substring(0, newline)] = chunk
        .substring(newline + 1)
        .replaceFirst(RegExp(r'\n+$'), '');
  }

  return held;
}

/// [name] as Kotlin names an enum constant: `signOut` is `SIGN_OUT`.
String _upper(String name) => name
    .replaceAllMapped(RegExp('([a-z0-9])([A-Z])'), (m) => '${m[1]}_${m[2]}')
    .toUpperCase();

/// [name] as Kotlin names a class: `currentPassword` is `CurrentPassword`.
String _pascal(String name) => '${name[0].toUpperCase()}${name.substring(1)}';

String _key(FieldKey key) => switch (key) {
  FieldName(:final name) => _pascal(name),
  ProfileField(:final key) => 'Profile(key=$key)',
};

String _action(FormAction action) => switch (action) {
  FormCommand(:final name) => _pascal(name),
  _ => action.runtimeType.toString(),
};

String _control(SignupControl control) => switch (control) {
  PlainControl(:final name) => _pascal(name),
  DropdownControl() => 'Dropdown',
};

/// A screen as values: its head, alert, focus, then each block, one per
/// line, as the Android form's catalog test writes it.
String describe(ScreenContent content) {
  final lines = <String>[];

  if (content.back case final back?) {
    lines.add('back: ${back.label}');
  }

  lines.add('heading: ${content.heading}');

  if (content.subtitle case final subtitle?) {
    lines.add('subtitle: $subtitle');
  }

  if (content.mark case final mark?) {
    final tone = mark.tone;

    lines.add(
      'mark: ${_upper(mark.icon.name)}${tone == null ? '' : ' ${_upper(tone.name)}'}',
    );
  }

  if (content.tabs case final tabs?) {
    lines.add(
      'tabs: ${tabs.tabs.map((it) => it.current ? '[${it.label}]' : it.label).join(' | ')}',
    );
  }

  if (content.alert case final alert?) {
    lines.add('alert: ${alert.tone.rawValue}: ${alert.text}');
  }

  if (content.focus case final focus?) {
    lines.add('focus: ${_focus(focus)}');
  }

  if (content.wide) {
    lines.add('wide');
  }

  if (content.cancel case final cancel?) {
    lines.add('cancel: ${cancel.label}');
  }

  for (final section in content.sections) {
    lines.add('part');

    for (final block in section) {
      lines.addAll(_block(block, '  '));
    }
  }

  return lines.join('\n');
}

String _focus(FocusTarget target) => switch (target) {
  FieldFocus(:final key) => 'field ${_key(key)}',
  ButtonFocus(:final action) => 'button ${_action(action)}',
  ErrorSummaryFocus() => 'error summary',
};

String _words(List<String?> parts) =>
    [for (final part in parts) ?part].join(' ');

String _field(FieldBlock field) => _words([
  'field ${_key(field.key)} ${_upper(field.role.name)} "${field.label}"',
  if (field.hint case final hint?) 'hint "$hint"',
  if (field.note case final note?) 'note "$note"',
  if (field.error case final error?) 'error "$error"',
  if (field.optional != null) 'optional',
  if (field.locked case final locked?) 'locked "$locked"',
  if (field.readOnly) 'read-only',
  if (field.disabled) 'disabled',
]);

String _signup(SignupFieldBlock field) => _words([
  'signup ${_key(field.key)} ${_control(field.control)} "${field.label}"',
  if (field.hint case final hint?) 'hint "$hint"',
  if (field.note case final note?) 'note "$note"',
  if (field.error case final error?) 'error "$error"',
  if (field.optional != null) 'optional',
  if (field.shown case final shown?) 'shows "$shown"',
  if (field.locked case final locked?) 'locked "$locked"',
  if (field.readOnly) 'read-only',
  if (field.disabled) 'disabled',
]);

String _button(ButtonBlock button) => _words([
  'button ${_upper(button.style.name)} "${button.label}"',
  if (button.icon case final icon?) 'icon ${_upper(icon.name)}',
  if (button.busy) 'busy "${button.busyLabel ?? ''}"',
  if (button.disabled) 'disabled',
]);

String _rowAction(RowAction action) => switch (action) {
  RowButton(:final label) => 'button "$label"',
  RowLink(:final label) => 'link "$label"',
  RowMenu(:final label, :final items) =>
    'menu "$label" (${items.map((it) => '${it.label}${it.danger ? ' danger' : ''}${it.disabled ? ' disabled' : ''}').join(', ')})',
};

String _sectionButton(SectionButton button) =>
    '${_upper(button.style.name)} "${button.label}"'
    '${button.icon == null ? '' : ' icon ${_upper(button.icon!.name)}'}';

String _pairSide(Block side) => switch (side) {
  SignupFieldBlock() => _signup(side),
  FieldBlock() => _field(side),
  _ => side.runtimeType.toString(),
};

List<String> _block(Block block, String indent) {
  final deeper = '$indent  ';

  List<String> children(List<Block> blocks) => [
    for (final child in blocks) ..._block(child, deeper),
  ];

  return switch (block) {
    FieldBlock() => [
      block.code ? '${indent}code ${_field(block)}' : indent + _field(block),
    ],
    SignupFieldBlock() => [indent + _signup(block)],
    PairBlock(:final start, :final end) => [
      '${indent}pair',
      deeper + _pairSide(start),
      deeper + _pairSide(end),
    ],
    ButtonBlock() => [indent + _button(block)],
    ActionsBlock(:final buttons) => [
      '${indent}actions',
      for (final button in buttons) deeper + _button(button),
    ],
    LinksBlock(:final links) => [
      '${indent}links ${links.map((it) => '${it.back ? '< ' : ''}"${it.label}"').join(' | ')}',
    ],
    ParagraphBlock(:final text) => ['${indent}paragraph "$text"'],
    DetailBlock(:final text) => ['${indent}detail "$text"'],
    HintBlock(:final text) => ['${indent}hint "$text"'],
    NoticeBlock(:final message) => [
      '${indent}notice ${message.tone.rawValue} "${message.text}"',
    ],
    ErrorSummaryBlock(:final title, :final items) => [
      '${indent}error summary "$title"',
      for (final item in items) '$deeper${_key(item.field)} "${item.text}"',
    ],
    CopyBoxBlock(:final value, :final copy, :final label) => [
      '${indent}copy "$value" "$copy"${label == null ? '' : ' label "$label"'}',
    ],
    CodeGridBlock(:final codes) => ['${indent}codes ${codes.join(' ')}'],
    SectionBlock(
      :final title,
      :final icon,
      :final badge,
      :final detail,
      :final blocks,
    ) =>
      [
        indent +
            _words([
              'section "$title"',
              if (icon != null) 'icon ${_upper(icon.name)}',
              if (badge != null)
                'badge ${_upper(badge.tone.name)} "${badge.text}"',
              if (detail != null) 'detail "$detail"',
            ]),
        ...children(blocks),
      ],
    RowsBlock(:final rows, :final footer) => [
      '${indent}rows',
      for (final row in rows)
        deeper +
            _words([
              'row "${row.title}"',
              switch (row.mark) {
                RowIcon(:final icon) => 'icon ${_upper(icon.name)}',
                RowProvider(:final mark) => 'provider ${_upper(mark.name)}',
                null => null,
              },
              if (row.badges.isNotEmpty)
                'badges ${row.badges.map((it) => '${_upper(it.tone.name)} "${it.text}"').join(', ')}',
              if (row.detail case final detail?) 'detail "$detail"',
              if (row.action case final action?) _rowAction(action),
            ]),
      if (footer != null)
        '$deeper'
            'foot "${footer.noteText}"'
            '${footer.note.where((it) => it.bold).map((it) => ' bold "${it.text}"').join()}'
            '${footer.actions.map((it) => ' [${_sectionButton(it)}]').join()}',
    ],
    EmptyStateBlock(:final title, :final icon, :final detail, :final action) =>
      [
        indent +
            _words([
              'empty "$title"',
              if (icon != null) 'icon ${_upper(icon.name)}',
              if (detail != null) 'detail "$detail"',
              if (action != null) '[${_sectionButton(action)}]',
            ]),
      ],
    SaveBarBlock(
      :final state,
      :final note,
      :final saving,
      :final discard,
      :final save,
    ) =>
      [
        indent +
            _words([
              'save bar ${_upper(state.name)} "$note"',
              if (saving) 'saving',
              if (discard != null) _button(discard),
              if (save != null) _button(save),
            ]),
      ],
    FieldsetBlock(:final legend, :final blocks) => [
      '${indent}fieldset "$legend"',
      ...children(blocks),
    ],
    RadioChoicesBlock(
      :final items,
      :final accessibilityLabel,
      :final disabled,
    ) =>
      [
        '${indent}radios "$accessibilityLabel" '
            '${items.map((it) => it.selected ? '(*) ${it.text}' : '( ) ${it.text}').join(' | ')}'
            '${disabled ? ' disabled' : ''}',
      ],
    ChoiceBlock(:final icon, :final title, :final detail) => [
      '${indent}choice ${_upper(icon.name)} "$title" "$detail"',
    ],
    BodyBlock(:final blocks) => ['${indent}body', ...children(blocks)],
    GroupBlock(:final blocks) => ['${indent}group', ...children(blocks)],
    DisclosureBlock(:final title, :final blocks) => [
      '${indent}disclosure "$title"',
      ...children(blocks),
    ],
    MethodRowsBlock(:final rows) => [
      '${indent}methods',
      for (final row in rows)
        '$deeper${_upper(row.icon.name)} "${row.title}" "${row.detail}"',
    ],
    StepBlock(:final number, :final title) => [
      '${indent}step $number "$title"',
    ],
    _ => [indent + block.runtimeType.toString()],
  };
}
