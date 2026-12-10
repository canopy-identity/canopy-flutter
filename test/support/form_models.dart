import 'package:canopy_flutter/src/form/blocks.dart';
import 'package:canopy_flutter/src/form/fields.dart';
import 'package:canopy_flutter/src/form/sign_in_flow.dart';
import 'package:canopy_flutter/src/form/sign_in_model.dart';
import 'package:canopy_flutter/src/form/sign_in_types.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:flutter_test/flutter_test.dart';

import 'form_fixtures.dart';

/// The models the screen tests drive, and what they read back from what a
/// model draws.
abstract final class FormModels {
  /// The address of an emailed link to [page], with [token] when there is
  /// one.
  static CanopySignInStart link(String page, [String? token]) =>
      CanopySignInStart.link(
        'https://app.example.test/$page${token == null ? '' : '?token=$token'}',
      );

  /// A form over [calls], opened at [start], its outcomes noted in
  /// [outcomes].
  static SignInModel model(
    FakeCalls calls, {
    CanopySignInStart start = CanopySignInStart.signIn,
    List<CanopySignInOutcome>? outcomes,
  }) => SignInModel(
    client: calls,
    start: start,
    options: const CanopySignInOptions(
      returnUrl: 'com.example.app://signed-in',
    ),
    platform: const FormPlatform(passkeys: false, webAuthn: true),
    deviceLanguages: const ['en'],
    onOutcome: outcomes?.add,
  );
}

/// Lets every request the form made, and what it does with each answer, run.
Future<void> settle() => pumpEventQueue();

/// What a model draws, read back.
extension DrawnModel on SignInModel {
  /// Every block drawn now, those inside disclosures included.
  List<Block> get blocks => content?.blocks ?? const [];

  /// The text or code field [key] drawn now.
  FieldBlock field(FieldKey key) {
    final found = blocks.whereType<FieldBlock>().where((it) => it.key == key);

    expect(found, isNotEmpty, reason: 'no field $key on ${state?.page}');

    return found.first;
  }

  /// The sign-up field [key] drawn now, a name or one of the Environment's
  /// own.
  SignupFieldBlock signupField(FieldKey key) {
    final found = blocks.whereType<SignupFieldBlock>().where(
      (it) => it.key == key,
    );

    expect(
      found,
      isNotEmpty,
      reason: 'no sign-up field $key on ${state?.page}',
    );

    return found.first;
  }

  /// The buttons drawn now.
  List<ButtonBlock> get buttons => blocks.whereType<ButtonBlock>().toList();

  /// The words for [key] in the language shown.
  String word(WordingKey key) => words!.get(key);
}
