import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'blocks.dart';
import 'screen_content.dart';
import 'stylesheet.dart';

/// One part of a drawing: a [MarkLine], a [MarkRing] or a [MarkDot], at an
/// opacity.
sealed class MarkShape {
  const MarkShape(this.opacity);

  /// How opaque it is drawn.
  final double opacity;
}

/// An SVG path, stroked.
final class MarkLine extends MarkShape {
  /// The path [d], stroked at [opacity].
  const MarkLine(this.d, [super.opacity = 1]);

  /// The path data.
  final String d;
}

/// A circle, stroked.
final class MarkRing extends MarkShape {
  /// A ring of radius [r] about ([cx], [cy]).
  const MarkRing(this.cx, this.cy, this.r, [super.opacity = 1]);

  /// Its centre across.
  final double cx;

  /// Its centre down.
  final double cy;

  /// Its radius.
  final double r;
}

/// A circle, filled.
final class MarkDot extends MarkShape {
  /// A dot of radius [r] about ([cx], [cy]).
  const MarkDot(this.cx, this.cy, this.r, [super.opacity = 1]);

  /// Its centre across.
  final double cx;

  /// Its centre down.
  final double cy;

  /// Its radius.
  final double r;
}

/// A filled path in its own color, or in the text color where [color] is
/// `null`.
class MarkPath {
  /// The path [d] in [color].
  const MarkPath(this.color, this.d);

  /// Its color, or `null` for the text color.
  final Color? color;

  /// The path data.
  final String d;
}

/// A provider's mark, as the web form's icon draws it on its view box.
class MarkDrawing {
  /// [paths] on a square [viewBox].
  const MarkDrawing(this.viewBox, this.paths);

  /// The side of the square it is drawn on.
  final double viewBox;

  /// What it is made of, in order.
  final List<MarkPath> paths;
}

/// The web form's stroked icons, the same drawings: `viewBox="0 0 20 20"`,
/// `stroke-width="1.7"`.
abstract final class FormIcons {
  /// The side of the square every icon is drawn on.
  static const double viewBox = 20;

  /// The width of every icon's line.
  static const double strokeWidth = 1.7;

  /// What [icon] is drawn with.
  static List<MarkShape> shapes(FormIcon icon) => switch (icon) {
    FormIcon.error => const [
      MarkRing(10, 10, 7.6),
      MarkLine('M10 6.2v4.6M10 13.7v.1'),
    ],
    FormIcon.success => const [
      MarkRing(10, 10, 7.6),
      MarkLine('M6.8 10.3l2.2 2.2 4.3-4.7'),
    ],
    FormIcon.warning => const [
      MarkLine('M10 3.2l7.6 13.1H2.4z'),
      MarkLine('M10 8.3v3.6M10 14.1v.1'),
    ],
    FormIcon.key => const [
      MarkRing(7, 12.5, 3.6),
      MarkLine('M9.6 10l6-6M13.4 6.2l2 2M11.8 7.8l1.6 1.6'),
    ],
    FormIcon.back => const [MarkLine('M12 5l-5 5 5 5')],
    FormIcon.mail => [
      MarkLine(_rect(2.8, 4.5, 14.4, 11, 2)),
      const MarkLine('M3.5 5.5l6.5 5 6.5-5'),
    ],
    FormIcon.clock => const [
      MarkRing(10, 10, 7.6),
      MarkLine('M10 6v4.2l2.8 1.8'),
    ],
    FormIcon.lock => [
      MarkLine(_rect(4, 8.5, 12, 9, 2)),
      const MarkLine('M6.8 8.5V6.3a3.2 3.2 0 016.4 0v2.2'),
    ],
    FormIcon.user => const [
      MarkRing(10, 7, 3.2),
      MarkLine('M3.8 17c.6-3 3.2-4.8 6.2-4.8s5.6 1.8 6.2 4.8'),
    ],
    FormIcon.sso => [
      MarkLine(_rect(3, 3.5, 14, 13, 2)),
      const MarkLine('M6.5 7.5h3M6.5 10.5h7M6.5 13.5h5'),
    ],
    FormIcon.phone => [
      MarkLine(_rect(5.5, 2.5, 9, 15, 2)),
      const MarkLine('M9 14.8h2'),
    ],
    FormIcon.copy => [
      MarkLine(_rect(7, 7, 9.5, 9.5, 1.8)),
      const MarkLine(
        'M13 7V5.3A1.8 1.8 0 0011.2 3.5H5.3A1.8 1.8 0 003.5 5.3v5.9A1.8 1.8 '
        '0 005.3 13H7',
      ),
    ],
    // The web form downloads instead; a phone offers the system's share
    // sheet, drawn as an arrow leaving a tray, the mark Android and iOS give
    // sharing.
    FormIcon.share => const [
      MarkLine('M10 12.5V3.5M6.7 6.8L10 3.5l3.3 3.3'),
      MarkLine('M5 10.5v4.5A1.5 1.5 0 006.5 16.5h7A1.5 1.5 0 0015 15v-4.5'),
    ],
    FormIcon.signOut => const [
      MarkLine(
        'M8 3.5H5a1.5 1.5 0 00-1.5 1.5v10A1.5 1.5 0 005 16.5h3M12.5 13.5L16 '
        '10l-3.5-3.5M16 10H8',
      ),
    ],
    FormIcon.shield => const [
      MarkLine(_shieldOutline),
      MarkLine('M7.3 10l1.9 1.9 3.6-3.8'),
    ],
    FormIcon.shieldOff => const [
      MarkLine(_shieldOutline),
      MarkLine('M8 8l4 4M12 8l-4 4'),
    ],
    FormIcon.laptop => [
      MarkLine(_rect(4, 4.5, 12, 8.5, 1.5)),
      const MarkLine('M2.5 15.5h15'),
    ],
    FormIcon.question => const [
      MarkRing(10, 10, 7.6),
      MarkLine('M7.9 7.8a2.2 2.2 0 014.2.9c0 1.5-2.1 1.8-2.1 3M10 14.1v.1'),
    ],
    FormIcon.codes => [
      MarkLine(_rect(3, 4, 14, 12, 2)),
      const MarkLine('M6.5 8h7M6.5 12h4'),
    ],
    FormIcon.plus => const [MarkLine('M10 4.5v11M4.5 10h11')],
    // The web form fills these three dots rather than stroking them.
    FormIcon.more => const [
      MarkDot(5, 10, 1.5),
      MarkDot(10, 10, 1.5),
      MarkDot(15, 10, 1.5),
    ],
  };

  static const String _shieldOutline =
      'M10 2.8l6 2.3v4.4c0 3.8-2.6 6.4-6 7.7-3.4-1.3-6-3.9-6-7.7V5.1z';

  /// The chevron that leads onward from a choice (`chevronRight`), mirrored
  /// in a right-to-left language.
  static const List<MarkShape> chevronForward = [MarkLine('M8 5l5 5-5 5')];

  /// The chevron that ends a dropdown (`chevronDown`).
  static const List<MarkShape> chevronDown = [
    MarkLine('M5.5 8l4.5 4.5L14.5 8'),
  ];

  /// The tick in a ticked box and beside a finished step (`tick`).
  static const List<MarkShape> tick = [MarkLine('M4.8 10.4l3.4 3.4 7-7.4')];

  /// The custom provider's mark, mirrored in a right-to-left language.
  static const List<MarkShape> generic = [
    MarkLine(
      'M8 4H5.5A1.5 1.5 0 0 0 4 5.5v9A1.5 1.5 0 0 0 5.5 16H8M11 6.5l3.5 '
      '3.5-3.5 3.5M14.5 10H8',
    ),
  ];

  /// The attribution mark, as the web form's `canopy` icon draws it on
  /// `viewBox="0 0 28 28"`: the leaves at `r="2.6"` and
  /// `r="2.2" opacity=".85"`, and the branches at `stroke-width="1.4"
  /// opacity=".7"`.
  static const List<MarkShape> attribution = [
    MarkDot(14, 8.5, 2.6),
    MarkDot(8.5, 19, 2.2, SheetAttribution.leafOpacity),
    MarkDot(19.5, 19, 2.2, SheetAttribution.leafOpacity),
    MarkLine(
      'M14 11v3M14 14H8.5v2.6M14 14h5.5v2.6',
      SheetAttribution.branchOpacity,
    ),
  ];

  /// Whether [icon] is turned around in a right-to-left language
  /// (`.hp-mirror`).
  static bool mirrors(FormIcon icon) => icon == FormIcon.back;

  /// An SVG `<rect x y width height rx>` as a path.
  static String _rect(
    double x,
    double y,
    double width,
    double height,
    double r,
  ) =>
      'M${x + r} ${y}h${width - 2 * r}a$r $r 0 0 1 $r ${r}v${height - 2 * r}'
      'a$r $r 0 0 1 -$r ${r}h-${width - 2 * r}a$r $r 0 0 1 -$r -$r'
      'v-${height - 2 * r}a$r $r 0 0 1 $r -${r}z';

  /// A known provider's own mark, from the web form's drawings; `null` for
  /// the passkey and a custom provider.
  static MarkDrawing? provider(ProviderMark mark) => switch (mark) {
    ProviderMark.google => const MarkDrawing(48, [
      MarkPath(
        Color(0xFFFFC107),
        'M43.611 20.083H42V20H24v8h11.303c-1.649 4.657-6.08 8-11.303 8-6.627 '
        '0-12-5.373-12-12s5.373-12 12-12c3.059 0 5.842 1.154 7.961 '
        '3.039l5.657-5.657C34.046 6.053 29.268 4 24 4 12.955 4 4 12.955 4 '
        '24s8.955 20 20 20 20-8.955 20-20c0-1.341-.138-2.65-.389-3.917z',
      ),
      MarkPath(
        Color(0xFFFF3D00),
        'm6.306 14.691 6.571 4.819C14.655 15.108 18.961 12 24 12c3.059 0 '
        '5.842 1.154 7.961 3.039l5.657-5.657C34.046 6.053 29.268 4 24 4 '
        '16.318 4 9.656 8.337 6.306 14.691z',
      ),
      MarkPath(
        Color(0xFF4CAF50),
        'M24 44c5.166 0 9.86-1.977 13.409-5.192l-6.19-5.238A11.91 11.91 0 0 1 '
        '24 36c-5.202 0-9.619-3.317-11.283-7.946l-6.522 5.025C9.505 39.556 '
        '16.227 44 24 44z',
      ),
      MarkPath(
        Color(0xFF1976D2),
        'M43.611 20.083H42V20H24v8h11.303a12.04 12.04 0 0 1-4.087 '
        '5.571l.003-.002 6.19 5.238C36.971 39.205 44 34 44 '
        '24c0-1.341-.138-2.65-.389-3.917z',
      ),
    ]),
    ProviderMark.microsoft => const MarkDrawing(23, [
      MarkPath(Color(0xFFF25022), 'M1 1h10v10H1z'),
      MarkPath(Color(0xFF7FBA00), 'M12 1h10v10H12z'),
      MarkPath(Color(0xFF00A4EF), 'M1 12h10v10H1z'),
      MarkPath(Color(0xFFFFB900), 'M12 12h10v10H12z'),
    ]),
    ProviderMark.github => const MarkDrawing(24, [
      MarkPath(
        null,
        'M12 .297c-6.63 0-12 5.373-12 12 0 5.303 3.438 9.8 8.205 11.385.6.113'
        '.82-.258.82-.577 0-.285-.01-1.04-.015-2.04-3.338.724-4.042-1.61-'
        '4.042-1.61C4.422 18.07 3.633 17.7 3.633 17.7c-1.087-.744.084-.729'
        '.084-.729 1.205.084 1.838 1.236 1.838 1.236 1.07 1.835 2.809 1.305 '
        '3.495.998.108-.776.417-1.305.76-1.605-2.665-.3-5.466-1.332-5.466-'
        '5.93 0-1.31.465-2.38 1.235-3.22-.135-.303-.54-1.523.105-3.176 0 0 '
        '1.005-.322 3.3 1.23.96-.267 1.98-.399 3-.405 1.02.006 2.04.138 3 '
        '.405 2.28-1.552 3.285-1.23 3.285-1.23.645 1.653.24 2.873.12 3.176'
        '.765.84 1.23 1.91 1.23 3.22 0 4.61-2.805 5.625-5.475 5.92.42.36.81 '
        '1.096.81 2.22 0 1.606-.015 2.896-.015 3.286 0 .315.21.69.825.57C20'
        '.565 22.092 24 17.592 24 12.297c0-6.627-5.373-12-12-12',
      ),
    ]),
    ProviderMark.apple => const MarkDrawing(24, [
      MarkPath(
        null,
        'M12.152 6.896c-.948 0-2.415-1.078-3.96-1.04-2.04.027-3.91 1.183-'
        '4.961 3.014-2.117 3.675-.546 9.103 1.519 12.09 1.013 1.454 2.208 '
        '3.09 3.792 3.039 1.52-.065 2.09-.987 3.935-.987 1.831 0 2.35.987 '
        '3.96.948 1.637-.026 2.676-1.48 3.676-2.948 1.156-1.688 1.636-3.325 '
        '1.662-3.415-.039-.013-3.182-1.221-3.22-4.857-.026-3.04 2.48-4.494 '
        '2.597-4.559-1.429-2.09-3.623-2.324-4.39-2.376-2-.156-3.675 1.09-'
        '4.61 1.09zM15.53 3.83c.843-1.012 1.4-2.427 1.245-3.83-1.207.052-'
        '2.662.805-3.532 1.818-.78.896-1.454 2.338-1.273 3.714 1.338.104 '
        '2.715-.688 3.559-1.701',
      ),
    ]),
    ProviderMark.passkey || ProviderMark.generic => null,
  };
}

/// Reads SVG path data into a [Path]: moves, lines, horizontal and vertical
/// lines, cubic and quadratic curves with their smooth forms, elliptical
/// arcs and closes, absolute and relative, with numbers and arc flags written
/// as tightly as SVG allows (`.5.5`, `a1 1 0 01-1 1`).
Path svgPath(String d) => _paths[d] ??= _SvgPathReader(d).read();

/// Each path read once: the drawings are fixed, and drawn on every frame.
final Map<String, Path> _paths = {};

class _SvgPathReader {
  _SvgPathReader(this.data);

  final String data;
  int _at = 0;
  final Path _path = Path();
  Offset _current = Offset.zero;
  Offset _start = Offset.zero;
  Offset? _lastCubic;
  Offset? _lastQuad;

  static final RegExp _number = RegExp(
    r'[+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?',
  );

  Path read() {
    String? command;

    while (true) {
      _skip();

      if (_at >= data.length) {
        break;
      }

      final char = data[_at];

      if (RegExp('[MmLlHhVvCcSsQqTtAaZz]').hasMatch(char)) {
        command = char;
        _at += 1;
      } else if (command == null) {
        break;
      }

      command = _run(command);
    }

    return _path;
  }

  /// Runs one [command] and answers the command that repeats after it.
  String _run(String command) {
    final relative = command == command.toLowerCase();
    final base = relative ? _current : Offset.zero;

    Offset point() {
      final x = _numberAt();
      final y = _numberAt();

      return base + Offset(x, y);
    }

    switch (command.toUpperCase()) {
      case 'M':
        final to = point();

        _path.moveTo(to.dx, to.dy);
        _current = to;
        _start = to;
        _clearControls();

        // Pairs after a move are lines.
        return relative ? 'l' : 'L';
      case 'L':
        final to = point();

        _path.lineTo(to.dx, to.dy);
        _current = to;
        _clearControls();
      case 'H':
        final x = _numberAt() + (relative ? _current.dx : 0);

        _current = Offset(x, _current.dy);
        _path.lineTo(_current.dx, _current.dy);
        _clearControls();
      case 'V':
        final y = _numberAt() + (relative ? _current.dy : 0);

        _current = Offset(_current.dx, y);
        _path.lineTo(_current.dx, _current.dy);
        _clearControls();
      case 'C':
        final c1 = point();
        final c2 = point();
        final to = point();

        _path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, to.dx, to.dy);
        _lastCubic = c2;
        _lastQuad = null;
        _current = to;
      case 'S':
        final c1 = _reflect(_lastCubic);
        final c2 = point();
        final to = point();

        _path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, to.dx, to.dy);
        _lastCubic = c2;
        _lastQuad = null;
        _current = to;
      case 'Q':
        final c = point();
        final to = point();

        _path.quadraticBezierTo(c.dx, c.dy, to.dx, to.dy);
        _lastQuad = c;
        _lastCubic = null;
        _current = to;
      case 'T':
        final c = _reflect(_lastQuad);
        final to = point();

        _path.quadraticBezierTo(c.dx, c.dy, to.dx, to.dy);
        _lastQuad = c;
        _lastCubic = null;
        _current = to;
      case 'A':
        final rx = _numberAt().abs();
        final ry = _numberAt().abs();
        final rotation = _numberAt();
        final large = _flagAt();
        final sweep = _flagAt();
        final to = point();

        if (rx == 0 || ry == 0) {
          _path.lineTo(to.dx, to.dy);
        } else {
          _path.arcToPoint(
            to,
            radius: Radius.elliptical(rx, ry),
            rotation: rotation,
            largeArc: large,
            clockwise: sweep,
          );
        }

        _current = to;
        _clearControls();
      case 'Z':
        _path.close();
        _current = _start;
        _clearControls();
    }

    return command;
  }

  Offset _reflect(Offset? control) =>
      control == null ? _current : _current * 2 - control;

  void _clearControls() {
    _lastCubic = null;
    _lastQuad = null;
  }

  void _skip() {
    while (_at < data.length &&
        (data[_at] == ' ' ||
            data[_at] == ',' ||
            data[_at] == '\n' ||
            data[_at] == '\t')) {
      _at += 1;
    }
  }

  double _numberAt() {
    _skip();

    final match = _number.matchAsPrefix(data, _at);

    if (match == null) {
      throw FormatException('No number in the path', data, _at);
    }

    _at = match.end;

    return double.parse(match.group(0)!);
  }

  bool _flagAt() {
    _skip();

    if (_at >= data.length || (data[_at] != '0' && data[_at] != '1')) {
      throw FormatException('No arc flag in the path', data, _at);
    }

    final flag = data[_at] == '1';

    _at += 1;

    return flag;
  }
}

/// [shapes] drawn on a [viewBox] square [size] wide, stroked [strokeWidth]
/// wide in [color]; turned around in a right-to-left language when
/// [mirrored]. Screen readers skip it.
class StrokedMark extends StatelessWidget {
  /// [shapes] at [size] in [color].
  const StrokedMark(
    this.shapes, {
    super.key,
    required this.size,
    required this.color,
    this.viewBox = FormIcons.viewBox,
    this.strokeWidth = FormIcons.strokeWidth,
    this.mirrored = false,
  });

  /// What it is drawn with.
  final List<MarkShape> shapes;

  /// Its side.
  final double size;

  /// Its color.
  final Color color;

  /// The side of the square its shapes are drawn on.
  final double viewBox;

  /// Its line's width on [viewBox].
  final double strokeWidth;

  /// Turned around in a right-to-left language
  /// (`.hp-mirror:dir(rtl){transform:scaleX(-1)}`).
  final bool mirrored;

  @override
  Widget build(BuildContext context) {
    final flip = mirrored && Directionality.of(context) == TextDirection.rtl;
    final paint = CustomPaint(
      size: Size.square(size),
      painter: _StrokedPainter(shapes, color, viewBox, strokeWidth),
    );

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: flip ? Transform.flip(flipX: true, child: paint) : paint,
      ),
    );
  }
}

class _StrokedPainter extends CustomPainter {
  _StrokedPainter(this.shapes, this.color, this.viewBox, this.strokeWidth);

  final List<MarkShape> shapes;
  final Color color;
  final double viewBox;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / viewBox;

    canvas.save();
    canvas.scale(unit, unit);

    for (final shape in shapes) {
      final paint = Paint()
        ..color = color.withValues(alpha: color.a * shape.opacity)
        ..isAntiAlias = true
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = strokeWidth
        ..style = shape is MarkDot ? PaintingStyle.fill : PaintingStyle.stroke;

      switch (shape) {
        case MarkLine(:final d):
          canvas.drawPath(svgPath(d), paint);
        case MarkRing(:final cx, :final cy, :final r) ||
            MarkDot(:final cx, :final cy, :final r):
          canvas.drawCircle(Offset(cx, cy), r, paint);
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_StrokedPainter old) =>
      old.color != color ||
      old.shapes != shapes ||
      old.viewBox != viewBox ||
      old.strokeWidth != strokeWidth;
}

/// A known provider's [drawing] in its own colors, [color] where it has
/// none. Screen readers skip it.
class FilledMark extends StatelessWidget {
  /// [drawing] at [size].
  const FilledMark(
    this.drawing, {
    super.key,
    required this.size,
    required this.color,
  });

  /// What it is drawn with.
  final MarkDrawing drawing;

  /// Its side.
  final double size;

  /// The color of a path with none of its own.
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _FilledPainter(drawing, color),
    ),
  );
}

class _FilledPainter extends CustomPainter {
  _FilledPainter(this.drawing, this.color);

  final MarkDrawing drawing;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / drawing.viewBox;

    canvas.save();
    canvas.scale(unit, unit);

    for (final path in drawing.paths) {
      canvas.drawPath(
        svgPath(path.d),
        Paint()
          ..color = path.color ?? color
          ..isAntiAlias = true,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_FilledPainter old) =>
      old.drawing != drawing || old.color != color;
}

/// The passkey mark, a provider's own, or the generic one.
class ProviderMarkView extends StatelessWidget {
  /// [mark] at [size] in [color].
  const ProviderMarkView(
    this.mark, {
    super.key,
    required this.size,
    required this.color,
  });

  /// Which mark.
  final ProviderMark mark;

  /// Its side.
  final double size;

  /// Its color where it has none of its own.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final drawing = FormIcons.provider(mark);

    if (drawing != null) {
      return FilledMark(drawing, size: size, color: color);
    }

    if (mark == ProviderMark.passkey) {
      return StrokedMark(
        FormIcons.shapes(FormIcon.key),
        size: size,
        color: color,
      );
    }

    return StrokedMark(
      FormIcons.generic,
      size: size,
      color: color,
      mirrored: true,
    );
  }
}

/// The ring the busy button turns, three quarters of a circle, clockwise in
/// every language, as the web form's `.hp-spinner` does. Screen readers skip
/// it.
class Spinner extends StatefulWidget {
  /// A spinner [size] wide in [color].
  const Spinner({super.key, required this.size, required this.color});

  /// Its side.
  final double size;

  /// Its color.
  final Color color;

  @override
  State<Spinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<Spinner> with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: SheetButton.spinnerTurn,
  )..repeat();

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RotationTransition(
      turns: _turn,
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _RingPainter(widget.color),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const line = SheetButton.spinnerLineWidth;
    final rect = Rect.fromLTWH(
      line / 2,
      line / 2,
      size.width - line,
      size.height - line,
    );

    canvas.drawArc(
      rect,
      0,
      SheetButton.spinnerArc * 2 * math.pi,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = line
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color;
}
