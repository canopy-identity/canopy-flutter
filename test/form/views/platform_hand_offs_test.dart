import 'package:canopy_flutter/src/form/platform_hand_offs.dart';
import 'package:canopy_flutter/src/messages.g.dart';
import 'package:canopy_flutter/src/platform.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_platform.dart';

/// What the form hands to the system on a device, and the device's formats.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakePlatform platform;

  setUp(() {
    platform = FakePlatform();
    CanopyPlatform.instance = platform;
  });

  group('the hand-offs', () {
    test('a link opens in the app that handles it', () async {
      final system = PlatformFormSystem(platform);

      expect(await system.openUrl('otpauth://totp/x'), isTrue);
      expect(
        platform.form.calls.single.toString(),
        'openUrl[otpauth://totp/x]',
      );
    });

    test('a link no app opens answers false', () async {
      platform.form.opens = false;

      expect(
        await PlatformFormSystem(platform).openUrl('otpauth://x'),
        isFalse,
      );
    });

    test('a link whose call fails answers false', () async {
      platform.form.failure = PlatformException(code: 'gone');

      expect(
        await PlatformFormSystem(platform).openUrl('otpauth://x'),
        isFalse,
      );
    });

    test('text goes to the share sheet', () async {
      await PlatformFormSystem(platform).share('7KD2-9QWE');

      expect(platform.form.calls.single.toString(), 'share[7KD2-9QWE]');
    });

    test('a share sheet that does not open is no failure', () async {
      platform.form.failure = PlatformException(code: 'gone');

      await expectLater(PlatformFormSystem(platform).share('x'), completes);
    });

    test(
      'a value is copied through the channel, never Flutter\'s clipboard',
      () async {
        final copied = <Object?>[];

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'Clipboard.setData') {
                copied.add((call.arguments as Map<Object?, Object?>)['text']);
              }

              return null;
            });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null),
        );

        await PlatformFormSystem(platform).copy('JBSWY3DPEHPK3PXP');

        expect(platform.form.calls.single.toString(), 'copy[JBSWY3DPEHPK3PXP]');
        expect(copied, isEmpty);
      },
    );

    test('a copy whose call fails is no failure', () async {
      platform.form.failure = PlatformException(code: 'gone');

      await expectLater(PlatformFormSystem(platform).copy('x'), completes);
    });
  });

  group('the formats', () {
    final day = DateTime.utc(2026, 11, 3);

    test('a value not yet read answers none and is noted', () {
      final formats = PlatformFormats(platform);

      expect(formats.orList('en', ['a', 'b']), isNull);
      expect(formats.number('en', 5000), isNull);
      expect(formats.longDate('en', day), isNull);
      expect(formats.wanting, isTrue);
      expect(platform.form.calls, isEmpty);
    });

    test(
      'every value noted is read in one call per language, then kept',
      () async {
        final formats = PlatformFormats(platform);

        formats
          ..orList('en', ['a', 'b'])
          ..number('en', 5000)
          ..longDate('en', day)
          ..number('fr', 5000);
        await formats.read();

        expect(formats.wanting, isFalse);
        expect(platform.form.calls, hasLength(2));

        final english =
            platform.form.calls.first.arguments.single! as FormFormatsMessage;

        expect(english.language, 'en');
        expect(english.orLists.single.names, ['a', 'b']);
        expect(english.numbers, [5000]);
        expect(english.days, [day.millisecondsSinceEpoch]);
        expect(formats.orList('en', ['a', 'b']), '[en [a, b]]');
        expect(formats.number('en', 5000), '[en 5000.0]');
        expect(formats.number('fr', 5000), '[fr 5000.0]');
        expect(formats.longDate('en', day), '[en ${day.toString()}]');

        await formats.read();

        expect(platform.form.calls, hasLength(2));
      },
    );

    test('a value the device has no format for is kept as none', () async {
      final formats = PlatformFormats(platform);

      platform.form.written = (language, value) => null;
      formats.orList('en', ['a', 'b']);
      await formats.read();

      expect(formats.orList('en', ['a', 'b']), isNull);
      expect(formats.wanting, isFalse);
    });

    test('a failed read keeps every value as none', () async {
      final formats = PlatformFormats(platform);

      platform.form.failure = PlatformException(code: 'gone');
      formats.number('en', 2);
      await formats.read();

      expect(formats.number('en', 2), isNull);
      expect(formats.wanting, isFalse);
    });
  });
}
