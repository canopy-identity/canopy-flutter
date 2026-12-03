import 'dart:async';

import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/messages.g.dart';
import 'package:canopy_flutter/src/platform.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_platform.dart';

void main() {
  late FakePlatform platform;
  late CanopyClient client;

  setUp(() {
    platform = FakePlatform();
    CanopyPlatform.instance = platform;
  });

  /// Runs [body] with a client made inside the test, so its work runs in the
  /// test's fake time.
  void testWithClient(String description, WidgetTesterCallback body) {
    testWidgets(description, (tester) async {
      client = CanopyClient(
        issuer: 'https://auth.example.com/environments/env-1',
        clientId: 'client-1',
        redirectUri: 'com.example.app:/callback',
      );
      await tester.pump();
      await body(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      // Left to finish on the pump below, which runs the work the stream
      // subscriptions still have queued in the test's fake time.
      unawaited(client.dispose());
      await tester.pump();
    });
  }

  Widget app(Widget child) => Directionality(
    textDirection: TextDirection.ltr,
    child: CanopyScope(client: client, child: child),
  );

  /// A screen of [count] gates, each at its own node.
  Widget screen(int count, {String label = ''}) => app(
    Column(
      children: [
        Text('label $label'),
        for (var index = 0; index < count; index++)
          CanopyCan(
            permission: 'deals.write',
            nodeId: 'node-$index',
            fallback: Text('hidden $index'),
            child: Text('shown $index'),
          ),
      ],
    ),
  );

  group('CanopyScope', () {
    testWithClient('hands the client down', (tester) async {
      CanopyClient? found;

      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) {
              found = CanopyScope.of(context);

              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(found, same(client));
    });

    testWithClient('of throws without one', (tester) async {
      Object? thrown;

      await tester.pumpWidget(
        Builder(
          builder: (context) {
            try {
              CanopyScope.of(context);
            } catch (error) {
              thrown = error;
            }

            return const SizedBox.shrink();
          },
        ),
      );

      expect(thrown, isA<FlutterError>());
    });
  });

  group('CanopyCan', () {
    testWithClient('shows the child once allowed, the fallback before', (
      tester,
    ) async {
      platform.answers['deals.write@node-0'] = CheckResultMessage(
        allowed: true,
      );

      await tester.pumpWidget(screen(2));

      expect(find.text('hidden 0'), findsOneWidget);

      await tester.pump();

      expect(find.text('shown 0'), findsOneWidget);
      expect(find.text('hidden 1'), findsOneWidget);
    });

    testWithClient('a failed check shows the fallback', (tester) async {
      platform.answers['deals.write@node-0'] = CheckResultMessage(
        error: ErrorMessage(kind: ErrorKind.refused, code: 'server_error'),
      );

      await tester.pumpWidget(screen(1));
      await tester.pump();

      expect(find.text('hidden 0'), findsOneWidget);
    });

    testWithClient(
      'N gates built in one frame cross in one message of N checks',
      (tester) async {
        await tester.pumpWidget(screen(8));
        await tester.pump();

        expect(platform.checkMessages, hasLength(1));
        expect(platform.checkMessages.single.map(FakePlatform.key), [
          for (var index = 0; index < 8; index++) 'deals.write@node-$index',
        ]);
      },
    );

    testWithClient('a rebuild sends nothing', (tester) async {
      await tester.pumpWidget(screen(3));
      await tester.pump();

      final before = platform.calls.length;

      // The parent rebuilds with new widgets for the same checks.
      await tester.pumpWidget(screen(3, label: 'again'));
      await tester.pump();
      await tester.pumpWidget(screen(3, label: 'and again'));
      await tester.pump();

      expect(find.text('label and again'), findsOneWidget);
      expect(platform.calls.length, before);
    });

    testWithClient('a new node asks once for that gate', (tester) async {
      await tester.pumpWidget(
        app(
          const CanopyCan(
            permission: 'deals.write',
            nodeId: 'node-1',
            child: SizedBox.shrink(),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpWidget(
        app(
          const CanopyCan(
            permission: 'deals.write',
            nodeId: 'node-2',
            child: SizedBox.shrink(),
          ),
        ),
      );
      await tester.pump();

      expect(platform.checkMessages.map((m) => m.map(FakePlatform.key)), [
        ['deals.write@node-1'],
        ['deals.write@node-2'],
      ]);
    });

    testWithClient('a change makes every gate ask again, once, together', (
      tester,
    ) async {
      await tester.pumpWidget(screen(5));
      await tester.pump();

      expect(platform.checkMessages, hasLength(1));

      platform.answers['deals.write@node-2'] = CheckResultMessage(
        allowed: true,
      );
      platform.sendChange(SnapshotMessage(status: StatusMessage.signedIn));
      await tester.pump();
      await tester.pump();

      expect(platform.checkMessages, hasLength(2));
      expect(platform.checkMessages.last, hasLength(5));
      expect(find.text('shown 2'), findsOneWidget);
    });

    testWithClient('nothing is asked on a timer', (tester) async {
      await tester.pumpWidget(screen(4));
      await tester.pump();

      final before = platform.calls.length;

      await tester.pump(const Duration(hours: 1));

      expect(platform.calls.length, before);
      // testWidgets itself fails a test that leaves a timer pending.
    });
  });

  group('CanopySignedIn and CanopySignedOut', () {
    Widget gates() => app(
      const Column(
        children: [
          CanopySignedIn(fallback: Text('not in'), child: Text('in')),
          CanopySignedOut(fallback: Text('not out'), child: Text('out')),
        ],
      ),
    );

    testWithClient('show neither child while the session loads', (
      tester,
    ) async {
      platform.snapshot = SnapshotMessage(status: StatusMessage.loading);

      await tester.pumpWidget(gates());
      await tester.pump();

      expect(find.text('not in'), findsOneWidget);
      expect(find.text('not out'), findsOneWidget);
    });

    testWithClient('follow the session the native side reports', (
      tester,
    ) async {
      await tester.pumpWidget(gates());

      platform.sendChange(SnapshotMessage(status: StatusMessage.signedOut));
      await tester.pump();
      await tester.pump();

      expect(find.text('out'), findsOneWidget);
      expect(find.text('not in'), findsOneWidget);

      platform.sendChange(SnapshotMessage(status: StatusMessage.signedIn));
      await tester.pump();
      await tester.pump();

      expect(find.text('in'), findsOneWidget);
      expect(find.text('not out'), findsOneWidget);
    });

    testWithClient('ask the native side nothing', (tester) async {
      await tester.pumpWidget(gates());
      await tester.pump();
      await tester.pumpWidget(gates());
      await tester.pump();

      expect(platform.calls.map((call) => call.method), [
        'open',
        'getSnapshot',
      ]);
    });
  });
}
