import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'stylesheet.dart';

/// The height, in logical pixels, kept at the foot of [room] for a pinned
/// save bar [height] tall with its [gap] under it, or 0 where it would take
/// more than [SheetSaveBar.pinMaxShare] of the room and stays in its place.
double pinnedKept(double height, double gap, double room) =>
    height > 0 && height + gap <= room * SheetSaveBar.pinMaxShare
    ? height + gap
    : 0;

/// How far a pinned save bar whose place ends [foot] down the [room] is
/// drawn above that place: none while its place is in the room above the
/// [gap], else up to the foot of the room.
double pinnedLift(double foot, double room, double gap) =>
    math.max(0, foot - (room - gap));

/// The save bar as the form draws it at the foot of the room: [copy], [width]
/// wide and [height] tall, [left] from the room's start, over [surface].
@immutable
class PinnedSaveBar {
  /// The bar drawn at the foot of the room.
  const PinnedSaveBar({
    required this.copy,
    required this.left,
    required this.width,
    required this.height,
    required this.surface,
  });

  /// The bar, drawn as it is in its place.
  final Widget copy;

  /// Where it starts, from the room's start.
  final double left;

  /// Its width.
  final double width;

  /// Its height.
  final double height;

  /// The card's surface, drawn around its corners and in the gap under it
  /// rather than the form scrolling past.
  final Color surface;

  @override
  bool operator ==(Object other) =>
      other is PinnedSaveBar &&
      identical(other.copy, copy) &&
      other.left == left &&
      other.width == width &&
      other.height == height &&
      other.surface == surface;

  @override
  int get hashCode => Object.hash(copy, left, width, height, surface);
}

/// The save bar pinned to the foot of the room: the height kept there for it
/// ([kept], with its gap; 0 while it stays in its place), for a focused field
/// to show above it, and the bar drawn there ([pinned]) while its place is
/// below the room.
class SaveBarPin extends ChangeNotifier {
  double _kept = 0;
  PinnedSaveBar? _pinned;
  bool _live = true;

  /// The height kept.
  double get kept => _kept;

  /// The bar drawn at the foot of the room, or `null` while it is drawn in
  /// its place.
  PinnedSaveBar? get pinned => _pinned;

  /// Records what the bar's place says.
  void update(double kept, PinnedSaveBar? pinned) {
    // The bar leaving its form may say so once the form is gone.
    if (!_live || (kept == _kept && pinned == _pinned)) {
      return;
    }

    _kept = kept;
    _pinned = pinned;
    notifyListeners();
  }

  @override
  void dispose() {
    _live = false;
    super.dispose();
  }
}

/// The scrolling form, [child], and over it the save bar pinned to the foot
/// of the room while its place is below it.
class SaveBarPinScope extends StatefulWidget {
  /// The scope around [child], the scrolling form.
  const SaveBarPinScope({super.key, required this.child});

  /// The scrolling form.
  final Widget child;

  /// The pinned save bar of the form [context] is in, or `null` outside one.
  static SaveBarPin? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SaveBarPinInherited>()?.pin;

  @override
  State<SaveBarPinScope> createState() => _SaveBarPinScopeState();
}

class _SaveBarPinScopeState extends State<SaveBarPinScope> {
  final SaveBarPin _pin = SaveBarPin();

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SaveBarPinInherited(
    pin: _pin,
    child: Stack(
      children: [
        Positioned.fill(child: widget.child),
        ListenableBuilder(
          listenable: _pin,
          builder: (context, _) {
            final bar = _pin.pinned;

            if (bar == null) {
              return const SizedBox.shrink();
            }

            return Positioned(
              left: bar.left,
              width: bar.width,
              bottom: 0,
              height: bar.height + SheetSaveBar.pinGap,
              child: ColoredBox(
                color: bar.surface,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(height: bar.height, child: bar.copy),
                ),
              ),
            );
          },
        ),
      ],
    ),
  );
}

class _SaveBarPinInherited extends InheritedWidget {
  const _SaveBarPinInherited({required this.pin, required super.child});

  final SaveBarPin pin;

  @override
  bool updateShouldNotify(_SaveBarPinInherited old) => pin != old.pin;
}

/// While [pins], keeps the save bar in reach as the person edits: where its
/// place in the form is below the room the page shows (above the keyboard
/// while it is up), the form draws [copy] at the foot of that room, as a
/// sticky footer is, and leaves the place empty. It stays in its place where
/// it would take more than [SheetSaveBar.pinMaxShare] of the room, which then
/// belongs to the field being typed in. The page keeps the focused field
/// above it.
class PinnedToRoom extends SingleChildRenderObjectWidget {
  /// [child], the bar in its place, pinned as [copy] while [pins], over
  /// [surface].
  const PinnedToRoom({
    super.key,
    required this.pins,
    required this.surface,
    required this.copy,
    required super.child,
  });

  /// Discard and Save are offered, or the save is out.
  final bool pins;

  /// The card's surface.
  final Color surface;

  /// The bar as the form draws it at the foot of the room.
  final Widget copy;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderPinnedToRoom(
    pins: pins,
    surface: surface,
    copy: copy,
    position: Scrollable.maybeOf(context)?.position,
    pin: SaveBarPinScope.of(context),
  );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderPinnedToRoom renderObject,
  ) {
    renderObject
      ..pins = pins
      ..surface = surface
      ..copy = copy
      ..position = Scrollable.maybeOf(context)?.position
      ..pin = SaveBarPinScope.of(context);
  }
}

/// The save bar's place: says, each time the form is drawn or scrolled,
/// whether the bar is pinned, and stays empty while it is.
class RenderPinnedToRoom extends RenderProxyBox {
  /// The bar's place, pinned as [_copy] while [_pins], following [_position]
  /// and telling [_pin].
  RenderPinnedToRoom({
    required this._pins,
    required this._surface,
    required this._copy,
    required this._position,
    required this._pin,
  });

  double _kept = 0;
  PinnedSaveBar? _pinned;
  bool _empty = false;
  bool _told = true;

  bool _pins;

  /// Discard and Save are offered, or the save is out.
  set pins(bool value) {
    if (value != _pins) {
      _pins = value;
      markNeedsPaint();
    }
  }

  Color _surface;

  /// The card's surface.
  set surface(Color value) {
    if (value != _surface) {
      _surface = value;
      markNeedsPaint();
    }
  }

  Widget _copy;

  /// The bar as the form draws it at the foot of the room.
  set copy(Widget value) {
    if (!identical(value, _copy)) {
      _copy = value;
      markNeedsPaint();
    }
  }

  ScrollPosition? _position;

  /// The form's scrolling, which moves the bar's place.
  set position(ScrollPosition? value) {
    if (value == _position) {
      return;
    }

    if (attached) {
      _position?.removeListener(markNeedsPaint);
      value?.addListener(markNeedsPaint);
    }

    _position = value;
    markNeedsPaint();
  }

  SaveBarPin? _pin;

  /// Where the form is told whether the bar is pinned.
  set pin(SaveBarPin? value) {
    if (value == _pin) {
      return;
    }

    if (attached) {
      _pin?.removeListener(markNeedsPaint);
      value?.addListener(markNeedsPaint);
    }

    _pin = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _position?.addListener(markNeedsPaint);
    _pin?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _position?.removeListener(markNeedsPaint);
    _pin?.removeListener(markNeedsPaint);
    _tell(0, null);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final found = RenderAbstractViewport.maybeOf(this);
    final viewport = found is RenderBox ? found as RenderBox : null;
    var kept = 0.0;
    PinnedSaveBar? pinned;

    if (_pins && viewport != null && viewport.hasSize && hasSize) {
      final room = viewport.size.height;
      const gap = SheetSaveBar.pinGap;

      kept = pinnedKept(size.height, gap, room);

      if (kept > 0) {
        final start = MatrixUtils.transformPoint(
          getTransformTo(viewport),
          Offset.zero,
        );

        if (pinnedLift(start.dy + size.height, room, gap) > 0) {
          pinned = PinnedSaveBar(
            copy: _copy,
            left: start.dx,
            width: size.width,
            height: size.height,
            surface: _surface,
          );
        }
      }
    }

    _tell(kept, pinned);

    // The place stays empty while the form draws the bar pinned.
    final empty = _pin?.pinned != null;

    if (empty != _empty) {
      _empty = empty;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (attached) {
          markNeedsSemanticsUpdate();
        }
      });
    }

    if (!empty) {
      super.paint(context, offset);
    }
  }

  /// Tells the form, once the frame is drawn, the height kept and whether the
  /// bar is pinned.
  void _tell(double kept, PinnedSaveBar? pinned) {
    if (kept == _kept && pinned == _pinned) {
      return;
    }

    _kept = kept;
    _pinned = pinned;

    if (!_told) {
      return;
    }

    _told = false;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _told = true;
      _pin?.update(_kept, _pinned);
    });
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      !_empty && super.hitTest(result, position: position);

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (!_empty) {
      super.visitChildrenForSemantics(visitor);
    }
  }
}
