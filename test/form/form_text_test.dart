import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/form/footer.dart';
import 'package:canopy_flutter/src/form/formats.dart';
import 'package:canopy_flutter/src/form/wording_key.dart';
import 'package:canopy_flutter/src/form/words.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/form_fixtures.dart';

// The words, the language and the footer, as the web form reads them.
void main() {
  CanopyDirectAuthBranding branding([
    Map<String, Object?> changes = const {},
  ]) => FormFixtures.config(const {}, changes).branding;

  test("every key the form reads is in the Environment's text", () {
    final missing = [
      for (final key in WordingKey.values)
        if (FormFixtures.text.texts[key.key] == null) key.key,
    ];

    expect(missing, isEmpty);
  });

  test('a key with no text shows the key', () {
    expect(FormFixtures.words.named('no.such.key'), 'no.such.key');
  });

  test('placeholders are filled and unknown ones kept', () {
    final vars = {'name': WordValue.of('Ada')};

    expect(
      interpolate('Hello {{name}}, {{other}}', vars),
      'Hello Ada, {{other}}',
    );
  });

  test('plurals take the exact case, else other', () {
    const text = '{days, plural, =1 {# day} other {# days}}';

    expect(interpolate(text, {'days': WordValue.ofInt(1)}), '1 day');
    expect(interpolate(text, {'days': WordValue.ofInt(3)}), '3 days');
    expect(interpolate(text, const {}), text);
  });

  test('a refusal is worded by its code', () {
    final words = Words(
      FormFixtures.textWith(
        refusals: {'auth.invalid_credentials': 'Wrong address or password.'},
      ),
    );

    expect(
      words.refusal(FormFixtures.refused('auth.invalid_credentials')).text,
      'Wrong address or password.',
    );
    expect(
      words.refusal(FormFixtures.refused('nothing.known')).text,
      words.get(WordingKey.commonGenericError),
    );
  });

  test('too many attempts says the minutes rounded up', () {
    final words = Words(
      FormFixtures.textWith(
        changes: {
          WordingKey.errorsTooManyAttemptsBody.key: 'Wait {{minutes}}.',
        },
      ),
    );

    expect(
      words
          .refusal(
            FormFixtures.refused('rate_limited', status: 429, retryAfter: 61),
          )
          .text,
      'Wait 2.',
    );
    expect(
      words
          .refusal(
            FormFixtures.refused('rate_limited', status: 429, retryAfter: 5),
          )
          .text,
      'Wait 1.',
    );
    expect(
      words.refusal(FormFixtures.refused('rate_limited', status: 429)).text,
      'Wait 1.',
    );
  });

  test('an unanswered request says the device is offline', () {
    final message = FormFixtures.flow().refusal(
      const CanopyUnreachableException(
        url: 'https://example.test',
        reason: 'offline',
      ),
    );

    expect(message.text, FormFixtures.words.get(WordingKey.commonOffline));
  });

  test("the language is the app's, then the device's, then the default", () {
    const offered = ['en', 'fr', 'pt-BR'];

    expect(chooseLanguage('fr', offered, 'en', ['pt-BR']), 'fr');
    expect(chooseLanguage(null, offered, 'en', ['de', 'pt-br']), 'pt-BR');
    expect(chooseLanguage(null, offered, 'en', ['fr-CA']), 'fr');
    expect(chooseLanguage('de', offered, 'en', ['es']), 'en');
  });

  test('the footer draws only addresses the API takes', () {
    final footer = FormFooter.of(
      branding({
        'support_url': 'mailto:help@example.com',
        'terms_url': 'http://example.com/terms',
        'privacy_url': 'https://example.com/privacy',
        'attribution': true,
      }),
      FormFixtures.words,
    );
    final items = footer?.items ?? const <FooterItem>[];

    expect(
      [
        for (final item in items)
          if (item is FooterLink) item.url,
      ],
      ['mailto:help@example.com', 'https://example.com/privacy'],
    );
    expect(
      [
        for (final item in items)
          if (item is FooterAttribution) item.label,
      ],
      [FormFixtures.words.get(WordingKey.shellAttribution)],
    );
  });

  test('no footer with nothing to draw', () {
    expect(FormFooter.of(branding(), FormFixtures.words), isNull);
    expect(FooterAddress.policy.admits('HTTPS://example.com/terms'), isTrue);
  });
}
