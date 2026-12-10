import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'link_views.dart';
import 'resolved_theme.dart';
import 'stylesheet.dart';

/// One item of the form's menu: one that ends or removes something is drawn
/// in the theme's error color.
@immutable
class FormMenuItem {
  /// An item that says [label].
  const FormMenuItem(this.label, {this.danger = false, this.enabled = true});

  /// What it says.
  final String label;

  /// It ends or removes something.
  final bool danger;

  /// It can be chosen.
  final bool enabled;
}

/// Which edge of what opened it the menu lines up with.
enum FormMenuEdge {
  /// The end edge, as `.hp-menu__list{inset-inline-end:0}` sets a row's
  /// menu.
  end,

  /// The start edge, as a select's list opens under its field.
  start,
}

/// One item as a screen reader hears it: its words, its place, and whether
/// it can be chosen.
@immutable
class SpokenMenuItem {
  /// An item heard as [label], at [index] of [count].
  const SpokenMenuItem(
    this.label,
    this.index,
    this.count, {
    required this.enabled,
  });

  /// Its words.
  final String label;

  /// Its place, from 0.
  final int index;

  /// How many items the menu holds.
  final int count;

  /// It can be chosen.
  final bool enabled;

  @override
  bool operator ==(Object other) =>
      other is SpokenMenuItem &&
      other.label == label &&
      other.index == index &&
      other.count == count &&
      other.enabled == enabled;

  @override
  int get hashCode => Object.hash(label, index, count, enabled);

  @override
  String toString() => 'SpokenMenuItem($label, $index of $count, $enabled)';
}

/// What a screen reader hears of the menu: its title, then each item with
/// its place in it.
@immutable
class SpokenMenu {
  /// [title] and [items].
  const SpokenMenu(this.title, this.items);

  /// What [items] titled [title] is heard as.
  factory SpokenMenu.of(String title, List<FormMenuItem> items) => SpokenMenu(
    title,
    [
      for (final (index, item) in items.indexed)
        SpokenMenuItem(item.label, index, items.length, enabled: item.enabled),
    ],
  );

  /// Its title.
  final String title;

  /// Its items.
  final List<SpokenMenuItem> items;
}

/// Where the menu stands: lined up with [anchor]'s [edge] (the start edge is
/// the left in a left-to-right language and the right in a right-to-left
/// one), [gap] below it, or [gap] above it when it does not fit below, and
/// moved inside [bounds] (the window less the system bars, the cutout and
/// the keyboard) where it would cross an edge.
Offset placeMenu({
  required Rect anchor,
  required Rect bounds,
  required Size menu,
  required double gap,
  required FormMenuEdge edge,
  required TextDirection direction,
}) {
  final alignsLeft =
      (edge == FormMenuEdge.start) == (direction == TextDirection.ltr);
  final x = alignsLeft ? anchor.left : anchor.right - menu.width;
  final below = anchor.bottom + gap;
  final above = anchor.top - gap - menu.height;
  final y = below + menu.height <= bounds.bottom || above < bounds.top
      ? below
      : above;

  return Offset(
    x.clamp(bounds.left, math.max(bounds.right - menu.width, bounds.left)),
    y.clamp(bounds.top, math.max(bounds.bottom - menu.height, bounds.top)),
  );
}

/// The form's own menu, as the kit draws `.hp-menu__list`, around [child],
/// which opens it: a panel in the card's surface with a border, the panel
/// radius and a soft shadow, its items padded with the control radius, a
/// pressed item on the second surface, an item that ends or removes
/// something in the error color. It opens under [child] and flips above it
/// where there is no room below, stays inside the window, and closes on a
/// tap outside it, on Back, on Escape and after a choice. A screen reader
/// hears it as a list titled [title].
class FormMenu extends StatelessWidget {
  /// A menu of [items] opened by [child] while [controller] shows it.
  const FormMenu({
    super.key,
    required this.theme,
    required this.title,
    required this.items,
    required this.edge,
    required this.controller,
    required this.chosen,
    required this.child,
    this.matchWidth = false,
    this.dismissed,
  });

  /// The look.
  final ResolvedTheme theme;

  /// What a screen reader calls it.
  final String title;

  /// Its items.
  final List<FormMenuItem> items;

  /// Which edge of [child] it lines up with.
  final FormMenuEdge edge;

  /// Shows and hides it.
  final OverlayPortalController controller;

  /// Told the index of the item chosen, after it closes.
  final void Function(int index) chosen;

  /// Told it closed without a choice.
  final VoidCallback? dismissed;

  /// It is as wide as [child], as a select's list is as wide as its field;
  /// else as wide as its words, at least the kit's minimum.
  final bool matchWidth;

  /// What opens it.
  final Widget child;

  void _dismiss() {
    controller.hide();
    dismissed?.call();
  }

  @override
  Widget build(BuildContext context) => _BackCloses(
    open: controller.isShowing,
    close: _dismiss,
    child: _portal(),
  );

  Widget _portal() => OverlayPortal.overlayChildLayoutBuilder(
    controller: controller,
    overlayLocation: OverlayChildLocation.rootOverlay,
    overlayChildBuilder: (context, info) {
      final anchor = MatrixUtils.transformRect(
        info.childPaintTransform,
        Offset.zero & info.childSize,
      );
      final window = MediaQueryData.fromView(View.of(context));
      final covered = window.padding + window.viewInsets;
      final bounds = Rect.fromLTRB(
        covered.left,
        covered.top,
        info.overlaySize.width - covered.right,
        info.overlaySize.height - covered.bottom,
      );

      return _OpenMenu(
        theme: theme,
        spoken: SpokenMenu.of(title, items),
        items: items,
        anchor: anchor,
        bounds: bounds,
        edge: edge,
        width: matchWidth ? anchor.width : null,
        dismiss: _dismiss,
        choose: (index) {
          controller.hide();
          chosen(index);
        },
      );
    },
    child: child,
  );
}

class _OpenMenu extends StatelessWidget {
  const _OpenMenu({
    required this.theme,
    required this.spoken,
    required this.items,
    required this.anchor,
    required this.bounds,
    required this.edge,
    required this.width,
    required this.dismiss,
    required this.choose,
  });

  final ResolvedTheme theme;
  final SpokenMenu spoken;
  final List<FormMenuItem> items;
  final Rect anchor;
  final Rect bounds;
  final FormMenuEdge edge;
  final double? width;
  final VoidCallback dismiss;
  final void Function(int index) choose;

  @override
  Widget build(BuildContext context) {
    final colors = theme.colors;
    final direction = Directionality.of(context);
    final panel = Container(
      constraints: BoxConstraints(
        minWidth: width ?? SheetMenu.minWidth,
        maxWidth: width ?? math.max(bounds.width, SheetMenu.minWidth),
        maxHeight: math.max(bounds.height, 0),
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(theme.radius.panel),
        border: Border.all(color: colors.line, width: SheetMenu.borderWidth),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000)
                .withValues(alpha: SheetMenu.shadowOpacity),
            offset: const Offset(0, SheetMenu.shadowY),
            blurRadius: SheetMenu.shadowBlur,
            spreadRadius: SheetMenu.shadowSpread,
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SheetMenu.padding),
        child: IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, item) in items.indexed)
                IndexedSemantics(
                  index: index,
                  child: _ItemView(
                    theme,
                    item,
                    spoken.items[index],
                    () => choose(index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
      },
      child: Actions(
        actions: {
          DismissIntent: CallbackAction<DismissIntent>(
            onInvoke: (_) {
              dismiss();

              return null;
            },
          ),
        },
        // The menu takes the keyboard's focus while open, so Escape and the
        // arrow keys reach it.
        child: FocusScope(
          child: Focus(
            autofocus: true,
            child: Stack(
              children: [
                // A tap outside the menu closes it and goes no further.
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: dismiss,
                    child: const SizedBox.expand(),
                  ),
                ),
                CustomSingleChildLayout(
                  delegate: _MenuPlacement(anchor, bounds, edge, direction),
                  child: Semantics(
                    container: true,
                    scopesRoute: true,
                    namesRoute: true,
                    explicitChildNodes: true,
                    label: spoken.title,
                    child: panel,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The menus open in one form, which the form's own Back reads: a Back that
/// closes a menu does nothing more.
class OpenMenus {
  final Set<Object> _open = {};

  /// A menu is open.
  bool get any => _open.isNotEmpty;

  void _mark(Object menu, {required bool open}) =>
      open ? _open.add(menu) : _open.remove(menu);
}

/// Hands [menus] to the form's menus below it.
class OpenMenusScope extends InheritedWidget {
  /// [menus] for the menus in [child].
  const OpenMenusScope({super.key, required this.menus, required super.child});

  /// The form's open menus.
  final OpenMenus menus;

  /// The nearest scope's open menus, if any.
  static OpenMenus? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<OpenMenusScope>()?.menus;

  @override
  bool updateShouldNotify(OpenMenusScope oldWidget) =>
      !identical(menus, oldWidget.menus);
}

/// While the menu is [open], Back closes it rather than leaving the screen.
/// It stands around what opens the menu, inside the screen's route, where
/// Back reaches it, and marks the menu open in the form's [OpenMenus].
class _BackCloses extends StatefulWidget {
  const _BackCloses({
    required this.open,
    required this.close,
    required this.child,
  });

  final bool open;
  final VoidCallback close;
  final Widget child;

  @override
  State<_BackCloses> createState() => _BackClosesState();
}

class _BackClosesState extends State<_BackCloses> {
  OpenMenus? _menus;

  @override
  void dispose() {
    _menus?._mark(this, open: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final menus = OpenMenusScope.maybeOf(context);

    if (!identical(menus, _menus)) {
      _menus?._mark(this, open: false);
      _menus = menus;
    }

    menus?._mark(this, open: widget.open);

    return PopScope<Object?>(
      canPop: !widget.open,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          widget.close();
        }
      },
      child: widget.child,
    );
  }
}

class _MenuPlacement extends SingleChildLayoutDelegate {
  _MenuPlacement(this.anchor, this.bounds, this.edge, this.direction);

  final Rect anchor;
  final Rect bounds;
  final FormMenuEdge edge;
  final TextDirection direction;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => placeMenu(
    anchor: anchor,
    bounds: bounds,
    menu: childSize,
    gap: SheetMenu.gap,
    edge: edge,
    direction: direction,
  );

  @override
  bool shouldRelayout(_MenuPlacement old) =>
      old.anchor != anchor ||
      old.bounds != bounds ||
      old.edge != edge ||
      old.direction != direction;
}

/// One item (`.hp-menu__item`), on the second surface while pressed.
class _ItemView extends StatefulWidget {
  const _ItemView(this.theme, this.item, this.spoken, this.choose);

  final ResolvedTheme theme;
  final FormMenuItem item;
  final SpokenMenuItem spoken;
  final VoidCallback choose;

  @override
  State<_ItemView> createState() => _ItemViewState();
}

class _ItemViewState extends State<_ItemView> {
  bool _pressed = false;

  void _press(bool pressed) {
    if (pressed != _pressed) {
      setState(() => _pressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final item = widget.item;
    final color = item.danger ? theme.colors.error : theme.colors.text;

    return Pressable(
      label: widget.spoken.label,
      onTap: item.enabled ? widget.choose : null,
      child: Listener(
        onPointerDown: (_) => _press(item.enabled),
        onPointerUp: (_) => _press(false),
        onPointerCancel: (_) => _press(false),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: SheetMenu.itemPaddingInline,
            vertical: SheetMenu.itemPaddingBlock,
          ),
          decoration: BoxDecoration(
            color: _pressed ? theme.colors.surface2 : null,
            borderRadius: BorderRadius.circular(theme.radius.control),
          ),
          child: Text(
            item.label,
            textAlign: TextAlign.start,
            style: theme.body(
              SheetMenu.itemFontSize,
              item.enabled
                  ? color
                  : color.withValues(alpha: SheetButton.disabledOpacity),
            ),
          ),
        ),
      ),
    );
  }
}
