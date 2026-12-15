import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:canopy_flutter/canopy_flutter.dart';
import 'package:canopy_flutter/src/direct_api_types.dart';
import 'package:canopy_flutter/src/form/footer.dart';
import 'package:canopy_flutter/src/form/form_fields.dart';
import 'package:canopy_flutter/src/form/form_host.dart';
import 'package:canopy_flutter/src/form/platform_hand_offs.dart';
import 'package:canopy_flutter/src/form/screen_content.dart';
import 'package:canopy_flutter/src/form/screen_view.dart';
import 'package:canopy_flutter/src/form/screens.dart';
import 'package:canopy_flutter/src/form/words.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/account_catalog.dart';
import '../support/form_catalog.dart';
import '../support/form_fixtures.dart';
import '../support/message_json.dart';
import 'image_comparison.dart';

/// How a state is drawn: in light or dark; in light at the largest text
/// size; in light with right-to-left wording; or in light with a customized
/// Environment's look.
enum SnapshotVariant {
  light('light'),
  dark('dark'),
  largestText('largest-text'),
  rtl('rtl'),
  brand('brand');

  const SnapshotVariant(this.folder);

  /// The folder its images are under.
  final String folder;
}

/// What the snapshots are drawn as: the folder of the snapshots repository
/// they belong in, and what differs between the two.
class SnapshotLook {
  /// A look named [name].
  const SnapshotLook({
    required this.name,
    required this.largestText,
    this.systemFont,
  });

  /// The folder of the snapshots repository its images are under.
  final String name;

  /// The text size of the largest-text variant, from the size the device is
  /// set to.
  final TextScaler Function(TextScaler device) largestText;

  /// The family the form's system font is drawn in, where the renderer has
  /// none of its own; `null` to draw the device's.
  final String? systemFont;
}

/// What is done with the images, read from the defines the run is given:
/// `CANOPY_SNAPSHOTS_MODE` is `record` or `compare`; `CANOPY_SNAPSHOTS` the
/// directory the images are written to or compared with, as
/// `<variant>/<group>/<state>.png`; `CANOPY_SNAPSHOTS_FAILURES` where each
/// state that differs is written, as drawn, as approved and the difference,
/// with a line for it in `failures.txt`; `CANOPY_SNAPSHOTS_FIXTURES` the
/// folder the brand variant's look is read from.
abstract final class SnapshotRun {
  static const String _mode = String.fromEnvironment('CANOPY_SNAPSHOTS_MODE');
  static const String _images = String.fromEnvironment('CANOPY_SNAPSHOTS');
  static const String _failures = String.fromEnvironment(
    'CANOPY_SNAPSHOTS_FAILURES',
  );
  static const String _fixtures = String.fromEnvironment(
    'CANOPY_SNAPSHOTS_FIXTURES',
  );

  /// Whether the images are written rather than compared.
  static bool get recording => _mode == 'record';

  /// The directory the images are written to or compared with.
  static Directory get images => Directory(_images);

  /// Where the differing states are written.
  static Directory get failures => Directory(_failures);

  /// The folder of the brand variant's look.
  static Directory get fixtures => Directory(_fixtures);

  /// Why the run cannot start, or `null` when it can.
  static String? get problem {
    if (_mode != 'record' && _mode != 'compare') {
      return 'CANOPY_SNAPSHOTS_MODE is "$_mode", not record or compare';
    }

    if (_images.isEmpty || _fixtures.isEmpty) {
      return 'CANOPY_SNAPSHOTS and CANOPY_SNAPSHOTS_FIXTURES must be set';
    }

    if (!recording && _failures.isEmpty) {
      return 'CANOPY_SNAPSHOTS_FAILURES must be set to compare';
    }

    return null;
  }
}

/// One state the catalogs list, drawn as the form draws it.
sealed class Shot {
  const Shot(this.id);

  /// The state's name, `<group>/<state>`.
  final String id;

  /// The words the form has read, whose direction the state is drawn in, or
  /// `null` where it has read none.
  Words? get words;

  /// The look the state is drawn in, or `null` before one is read.
  CanopyDirectAuthTheme? get theme;
}

/// A screen of the form, drawn in the Environment's look.
final class ScreenShot extends Shot {
  /// [content] with [fields] typed, in [theme].
  const ScreenShot(
    super.id,
    this.words, {
    required this.content,
    required this.fields,
    required this.theme,
  });

  @override
  final Words words;

  /// What the screen shows.
  final ScreenContent content;

  /// What is typed.
  final FormFields fields;

  @override
  final CanopyDirectAuthTheme theme;
}

/// The form before it has a look: loading, or the load that failed.
final class PlainShot extends Shot {
  /// Loading where [failure] is `null`, with Cancel where [cancels].
  const PlainShot(super.id, {this.failure, this.cancels = false});

  /// The failed load, or `null` while loading.
  final LoadFailure? failure;

  /// Whether Cancel is drawn.
  final bool cancels;

  @override
  Words? get words => null;

  @override
  CanopyDirectAuthTheme? get theme => null;
}

/// Every state as [variant] draws it: the sign-in form's, the account form's,
/// then the loading and failed-load states of each.
List<Shot> shots(SnapshotVariant variant) {
  final rtl = variant == SnapshotVariant.rtl;
  final words = rtl
      ? _rightToLeft(FormFixtures.recorded('config-reads', 2))
      : FormFixtures.words;
  final accountWords = rtl
      ? _rightToLeft(FormFixtures.recorded('config-reads-account', 0))
      : AccountSamples.words;
  final theme = variant == SnapshotVariant.brand
      ? brandTheme()
      : FormFixtures.theme;
  final signIn = CatalogStates(words).build();
  final failures = AccountCatalogStates.loads(
    accountWords,
    FormFooter.of(AccountSamples.config().branding, accountWords),
  );

  return [
    for (final entry in signIn)
      if (entry is CatalogScreen)
        ScreenShot(
          entry.id,
          words,
          content: entry.content(words),
          fields: entry.fields,
          theme: theme,
        ),
    for (final entry in AccountCatalogStates(accountWords).build())
      ScreenShot(
        entry.id,
        accountWords,
        content: entry.content(),
        fields: entry.fields,
        theme: theme,
      ),
    for (final entry in signIn)
      switch (entry) {
        CatalogScreen() => null,
        CatalogLoading() => PlainShot(entry.id),
        CatalogFailed(themed: true) => ScreenShot(
          entry.id,
          words,
          content: entry.content(words),
          fields: const FormFields(),
          theme: theme,
        ),
        CatalogFailed(themed: false, :final cancels) => PlainShot(
          entry.id,
          failure: entry.failure(words),
          cancels: cancels,
        ),
      },
    for (final (id, failure) in failures)
      failure.footer == null
          ? PlainShot(id, failure: failure)
          : ScreenShot(
              id,
              accountWords,
              content: failure.content(showsCancel: false),
              fields: const FormFields(),
              theme: theme,
            ),
  ].nonNulls.toList();
}

/// The words recorded in [json], read right to left.
Words _rightToLeft(Map<String, Object?> json) => Words(
  directAuthTextOf(directAuthTextMessageFromJson(json..['direction'] = 'rtl')),
);

/// The logo of the customized Environment's look: `brand-logo.png` in the
/// fixtures folder.
File get _brandLogo => File('${SnapshotRun.fixtures.path}/brand-logo.png');

/// The customized Environment's look, `brand-theme.json` in the fixtures
/// folder, with its logo addresses pointing at `brand-logo.png` beside it,
/// so the logo is read from the file rather than the API that served the
/// theme.
CanopyDirectAuthTheme brandTheme() {
  final json = (jsonDecode(
    File('${SnapshotRun.fixtures.path}/brand-theme.json').readAsStringSync(),
  ) as Map<Object?, Object?>).cast<String, Object?>();
  final brand = (json['brand']! as Map<Object?, Object?>)
      .cast<String, Object?>();
  final logo = (brand['logo']! as Map<Object?, Object?>)
      .cast<String, Object?>();
  final address = Uri.file(_brandLogo.absolute.path).toString();

  logo['url'] = address;
  logo['dark_url'] = address;
  brand['logo'] = logo;
  json['brand'] = brand;

  return directAuthThemeOf(directAuthThemeMessageFromJson(json));
}

/// A state's image under the images directory: `<variant>/<group>/<state>.png`.
String imagePath(SnapshotVariant variant, String id) =>
    '${variant.folder}/$id.png';

/// Every PNG under [directory], by its path from there.
List<String> imagesUnder(Directory directory) {
  if (!directory.existsSync()) {
    return [];
  }

  final root = '${directory.absolute.path}/';

  return [
    for (final file in directory.listSync(recursive: true))
      if (file is File && file.path.endsWith('.png'))
        file.absolute.path.substring(root.length),
  ]..sort();
}

/// Declares a test for every state in every variant, drawn in [look], and,
/// comparing, one for every approved image no state draws.
void defineScreenSnapshots(SnapshotLook look) {
  final problem = SnapshotRun.problem;

  if (problem != null) {
    test('screen snapshots', () => fail(problem));

    return;
  }

  final drawn = <String>{};

  for (final variant in SnapshotVariant.values) {
    for (final shot in shots(variant)) {
      final path = imagePath(variant, shot.id);

      drawn.add(path);
      testWidgets(_name(look, path), (tester) async {
        final png = await _render(tester, look, variant, shot);

        if (SnapshotRun.recording) {
          _write(png, File('${SnapshotRun.images.path}/$path'));
        } else {
          await _compare(tester, look, png, path);
        }
      });
    }
  }

  if (SnapshotRun.recording) {
    return;
  }

  for (final path in imagesUnder(SnapshotRun.images)) {
    if (drawn.contains(path)) {
      continue;
    }

    test(_name(look, path), () {
      final approved = File('${SnapshotRun.images.path}/$path');

      _write(approved.readAsBytesSync(), _failure(path, 'expected'));
      _report(look, path, 'an approved image of no state');
    });
  }
}

/// A state's image as failures name it: `<look>/<variant>/<group>/<state>`.
String _name(SnapshotLook look, String path) =>
    '${look.name}/${path.substring(0, path.length - '.png'.length)}';

/// Where a failing state's [kind] of image (`actual`, `expected` or `diff`)
/// is written.
File _failure(String path, String kind) => File(
  '${SnapshotRun.failures.path}/'
  '${path.substring(0, path.length - '.png'.length)}.$kind.png',
);

void _write(List<int> png, File file) {
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(png);
}

/// Records that the state at [path] failed, and why, in `failures.txt` and
/// in the test's failure.
Never _report(SnapshotLook look, String path, String why) {
  final line = '${_name(look, path)}: $why';

  SnapshotRun.failures.createSync(recursive: true);
  File('${SnapshotRun.failures.path}/failures.txt')
      .writeAsStringSync('$line\n', mode: FileMode.append);
  fail(line);
}

/// [png], the state drawn at [path], checked against its approved image:
/// a failure naming the state and what differs when it has none or it
/// differs, with the drawn image, the approved one and their difference
/// written under the failures directory.
Future<void> _compare(
  WidgetTester tester,
  SnapshotLook look,
  Uint8List png,
  String path,
) async {
  final approved = File('${SnapshotRun.images.path}/$path');

  if (!approved.existsSync()) {
    _write(png, _failure(path, 'actual'));
    _report(look, path, 'no approved image');
  }

  final expected = approved.readAsBytesSync();

  if (listEquals(png, expected)) {
    return;
  }

  final (difference, diff) = (await tester.runAsync(() async {
    final comparison = await ImageComparison.of(png, expected);
    final difference = comparison.difference;

    return (
      difference,
      difference == null ? null : await comparison.diff().png(),
    );
  }))!;

  if (difference == null) {
    return;
  }

  _write(png, _failure(path, 'actual'));
  _write(expected, _failure(path, 'expected'));
  _write(diff!, _failure(path, 'diff'));
  _report(look, path, difference);
}

/// A phone's screen in logical pixels, and the pixels each one is drawn in.
const Size _screen = Size(375, 667);
const double _pixelRatio = 2;

/// How many times the screen is grown to the content before its height is
/// taken as it is.
const int _attempts = 4;

/// How far the clock is slowed while a state is drawn, so a busy button's
/// spinner stands at its first turn rather than wherever the clock has
/// carried it.
const double _still = 1e9;

/// Long enough for every timer a drawn state starts to run out.
const Duration _timersRunOut = Duration(seconds: 3);

/// [shot] drawn in [variant] on a phone's screen, or as tall as its content
/// where it scrolls further, as PNG bytes.
Future<Uint8List> _render(
  WidgetTester tester,
  SnapshotLook look,
  SnapshotVariant variant,
  Shot shot,
) async {
  final boundary = GlobalKey();
  final view = tester.view;

  timeDilation = _still;
  view.devicePixelRatio = _pixelRatio;
  addTearDown(() {
    timeDilation = 1;
    view.reset();
  });

  if (variant == SnapshotVariant.brand) {
    await _loadLogo(tester);
  }

  var height = _screen.height;

  Future<void> draw() async {
    view.physicalSize = Size(_screen.width, height) * _pixelRatio;
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: Builder(
          builder: (context) => MediaQuery(
            data: _media(MediaQuery.of(context), look, variant),
            child: Localizations(
              locale: const Locale('en'),
              delegates: const [DefaultWidgetsLocalizations.delegate],
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: _SnapshotForm(
                  shot,
                  appearance: CanopyFormAppearance(
                    colorScheme: variant == SnapshotVariant.dark
                        ? CanopyColorScheme.dark
                        : CanopyColorScheme.light,
                  ),
                  systemFont: look.systemFont,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.pump();
  }

  await draw();

  for (var attempt = 0; attempt < _attempts; attempt++) {
    final needed = (height + _scrollsFurther(tester)).ceilToDouble();

    if (needed == height) {
      break;
    }

    height = needed;
    await draw();
  }

  if (variant == SnapshotVariant.brand) {
    _expectLogoDrawn(tester);
  }

  expect(tester.takeException(), isNull);

  final png = await tester.runAsync(() async {
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: _pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);

    image.dispose();

    return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  });

  await tester.pumpWidget(const SizedBox.shrink());

  // A busy state's timers run out on the test clock; on a phone they run on
  // the device's.
  if (tester.binding is AutomatedTestWidgetsFlutterBinding) {
    await tester.pump(_timersRunOut);
  }

  return png!;
}

/// The device's settings as [variant] draws: no system bars or keyboard,
/// the text size the variant sets, and light or dark.
MediaQueryData _media(
  MediaQueryData device,
  SnapshotLook look,
  SnapshotVariant variant,
) => device.copyWith(
  padding: EdgeInsets.zero,
  viewPadding: EdgeInsets.zero,
  viewInsets: EdgeInsets.zero,
  platformBrightness: variant == SnapshotVariant.dark
      ? Brightness.dark
      : Brightness.light,
  textScaler: variant == SnapshotVariant.largestText
      ? look.largestText(device.textScaler)
      : TextScaler.noScaling,
);

/// How much further than the screen the form's longest scroll view runs.
double _scrollsFurther(WidgetTester tester) {
  var further = 0.0;

  for (final element in find.byType(Scrollable).evaluate()) {
    final position = (element as StatefulElement).state as ScrollableState;

    if (position.position.axis == Axis.vertical) {
      final extent = position.position.maxScrollExtent;

      further = extent > further ? extent : further;
    }
  }

  return further;
}

/// Reads the brand logo from its file into the image cache, under the
/// address the brand theme gives it, so it is drawn as the screen is.
Future<void> _loadLogo(WidgetTester tester) async {
  final key = NetworkImage(Uri.file(_brandLogo.absolute.path).toString());
  final cache = PaintingBinding.instance.imageCache;

  if (cache.containsKey(key)) {
    return;
  }

  final logo = await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(_brandLogo.readAsBytesSync());
    final frame = await codec.getNextFrame();

    codec.dispose();

    return frame.image;
  });

  cache.putIfAbsent(
    key,
    () => OneFrameImageStreamCompleter(
      SynchronousFuture(ImageInfo(image: logo!)),
    ),
  );
}

/// Every brand mark drawn shows its logo.
void _expectLogoDrawn(WidgetTester tester) {
  final images = find.descendant(
    of: find.byType(BrandMark),
    matching: find.byType(RawImage),
  );

  for (final element in images.evaluate()) {
    expect((element.widget as RawImage).image, isNotNull);
  }

  if (find.byType(BrandMark).evaluate().isNotEmpty) {
    expect(images, findsWidgets, reason: 'the brand logo is drawn');
  }
}

/// The form widget's host around one state: the overlay, the text style,
/// the appearance over the nearest scope's, light or dark, the words'
/// direction and the system's back, as the sign-in and account forms do.
class _SnapshotForm extends StatefulWidget {
  const _SnapshotForm(
    this.shot, {
    required this.appearance,
    required this.systemFont,
  });

  final Shot shot;
  final CanopyFormAppearance appearance;
  final String? systemFont;

  @override
  State<_SnapshotForm> createState() => _SnapshotFormState();
}

class _SnapshotFormState extends State<_SnapshotForm> with FormHostState {
  @override
  PlatformFormats? get formats => null;

  @override
  Widget build(BuildContext context) => buildForm(context);

  @override
  Widget drawForm(BuildContext context) {
    final shot = widget.shot;
    final appearance = appearanceOf(context, widget.appearance);
    final dark = darkOf(context, shot.theme, appearance);
    final Widget drawn = switch (shot) {
      ScreenShot(:final content, :final fields, :final theme) => ScreenView(
        content: current(content)!,
        theme: theme,
        appearance: appearance,
        dark: dark,
        fields: fields,
        focusRequest: 0,
        edit: (_, _) {},
        perform: (_) {},
        open: (_) {},
      ),
      PlainShot(:final failure?, :final cancels) => PlainStatusView(
        dark: dark,
        failure: failure.message,
        retryLabel: failure.retry,
        retry: () {},
        cancelLabel: cancels ? failure.cancel : null,
        cancel: () {},
      ),
      PlainShot() => plainStatus(dark),
    };
    final form = withSystemBack(
      null,
      (_) {},
      inDirection(context, shot.words, drawn),
    );

    return switch (widget.systemFont) {
      final family? => DefaultTextStyle(
        style: TextStyle(fontFamily: family),
        child: form,
      ),
      null => form,
    };
  }
}
