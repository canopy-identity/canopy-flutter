import 'package:flutter_test/flutter_test.dart';

import '../support/form_catalog.dart';
import '../support/form_fixtures.dart';

/// The catalog lists each state under the name the other phones' catalogs
/// give it, so one name opens the same screen everywhere, and draws no
/// sentence with a placeholder left in it.
void main() {
  final screens = CatalogStates(FormFixtures.words).screens();
  final entries = CatalogStates(FormFixtures.words).build();

  test('every state is named as its state reads', () {
    for (final entry in screens) {
      expect(
        catalogStateName(entry.state),
        entry.id.split('~').first,
        reason: entry.id,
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

  test('the groups are listed in order, the loads last', () {
    expect({for (final entry in entries) entry.id.split('/').first}.toList(), [
      'sign-in',
      'sign-up',
      'verify',
      'reset',
      'second-factor',
      'set-up',
      'profile',
      'invitation',
      'signed-in',
      'load',
    ]);
  });

  test('the sign-in states carry the shared names', () {
    final ids = {for (final entry in entries) entry.id};

    for (final id in [
      'sign-in/login-password',
      'sign-in/login-password~every-way',
      'sign-in/login-password~footer',
      'sign-in/login-password~busy',
      'sign-in/login-password-alert-error',
      'sign-in/login-password-alert-success',
      'sign-in/login-password-invalid',
      'sign-in/login-password-narrowed',
      'sign-in/login-password-narrowed-ruled-out-alert-error',
      'sign-in/login-code',
      'sign-in/login-code-sent',
      'sign-in/login-providers',
      'sign-in/login-sso',
      'sign-in/login-sso~checking',
      'sign-in/login-sso-required-recovery',
    ]) {
      expect(ids, contains(id));
    }
  });

  test('the loads carry the shared names', () {
    expect(
      [
        for (final entry in entries)
          if (entry.id.startsWith('load/')) entry.id,
      ],
      [
        'load/loading',
        'load/failed',
        'load/failed-no-cancel',
        'load/failed-footer',
        'load/failed-unthemed',
        'load/failed-unthemed-no-cancel',
      ],
    );
  });

  test('every state describes, and no sentence keeps a placeholder', () {
    for (final entry in entries) {
      final content = entry.content(FormFixtures.words);

      if (entry is CatalogScreen) {
        expect(
          entry.state.alert?.text ?? '',
          isNot(contains('{{')),
          reason: entry.id,
        );
        expect(content, isNotNull, reason: entry.id);
      }

      expect(content.toString(), isNot(contains('{{')), reason: entry.id);
    }
  });

  test('every state is listed', () {
    expect(screens, hasLength(entries.length - 6));
    expect(entries.length, greaterThan(100));
  });
}
