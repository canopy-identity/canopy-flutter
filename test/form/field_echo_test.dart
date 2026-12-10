import 'dart:collection';

import 'package:canopy_flutter/src/form/field_echo.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:flutter_test/flutter_test.dart';

// A field and the model kept in step: what is typed is never overwritten by
// the model's value one keystroke behind, and what the model changes for
// itself is still written into the field.
void main() {
  test('a lagging echo never overwrites newer typing', () {
    final echo = FieldEcho()
      ..sent('a')
      ..sent('ab')
      ..sent('abc')
      ..sent('abcd');

    // The model's value for "abc" arrives after the field already holds
    // "abcd".
    expect(echo.modelHolds('abc', 'abcd'), isFalse);
    expect(echo.modelHolds('abcd', 'abcd'), isFalse);
  });

  test('every keystroke of a long string survives echoes arriving late', () {
    final echo = FieldEcho();
    const typed = 'abcdefghijklmnopqrstuvwxyz0123456789@e2e.test';
    var field = '';
    final echoes = Queue<String>();

    for (final character in typed.split('')) {
      field += character;
      echo.sent(field);
      echoes.addLast(field);

      // Every third keystroke, the oldest echo is answered late.
      if (field.length % 3 == 0) {
        final late = echoes.removeFirst();

        if (echo.modelHolds(late, field)) {
          field = late;
        }
      }
    }

    while (echoes.isNotEmpty) {
      final late = echoes.removeFirst();

      if (echo.modelHolds(late, field)) {
        field = late;
      }
    }

    expect(field, typed);
  });

  test('a value the model sets for itself is written into the field', () {
    final echo = FieldEcho()
      ..sent('s')
      ..sent('secret');

    expect(echo.modelHolds('secret', 'secret'), isFalse);

    // A refusal forgets the password.
    expect(echo.modelHolds('', 'secret'), isTrue);
  });

  test('a restored value is written into an empty field', () {
    expect(FieldEcho().modelHolds('ada@example.test', ''), isTrue);
  });

  test('a cleared field is not filled again by the value before it', () {
    final echo = FieldEcho()
      ..sent('ada')
      ..sent('');

    // The model's value from before the field was cleared arrives late.
    expect(echo.modelHolds('ada', ''), isFalse);
    expect(echo.modelHolds('', ''), isFalse);
  });

  test(
    'the model clearing after the field was empty once is still written',
    () {
      final echo = FieldEcho()
        ..sent('')
        ..sent('pw');

      expect(echo.modelHolds('pw', 'pw'), isFalse);
      expect(echo.modelHolds('', 'pw'), isTrue);
    },
  );

  group('what accessibility reads', () {
    test('a hidden password is spoken as one bullet per character', () {
      expect(spokenFieldText('pw1234567', hidden: true), '•••••••••');
    });

    test('a shown password and every other field are spoken as typed', () {
      expect(spokenFieldText('pw1234567', hidden: false), isNull);
    });

    test('password fields hide and codes do not', () {
      expect(FieldRole.currentPassword.secure, isTrue);
      expect(FieldRole.newPassword.secure, isTrue);
      expect(FieldRole.oneTimeCode.secure, isFalse);
      expect(FieldRole.recoveryCode.secure, isFalse);
    });
  });
}
