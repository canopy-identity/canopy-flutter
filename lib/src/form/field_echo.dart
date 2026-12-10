import 'dart:collection';

/// Keeps a field's own text and the model's value in step without losing what
/// is being typed. The field's text is the truth while the person types: each
/// text it sends the model is noted, and when the model's value comes back it
/// is written into the field only if the field never sent it, which means the
/// model changed it for a reason of its own (a screen drawn anew, a password
/// forgotten after a refusal, a value restored). A value the field did send is
/// an echo, perhaps of a keystroke the field has already moved past, and is
/// never written back.
class FieldEcho {
  /// What the field sent that the model has not yet been seen to hold, oldest
  /// first.
  final Queue<String> _pending = Queue<String>();

  /// The field sent [text] to the model.
  void sent(String text) {
    _pending.addLast(text);
  }

  /// The model now holds [value] while the field shows [fieldText]: whether
  /// to write [value] into the field.
  bool modelHolds(String value, String fieldText) {
    final pending = _pending.toList();
    final at = pending.lastIndexOf(value);

    if (at >= 0) {
      // The model caught up with the field this far; anything older is
      // answered too.
      for (var index = 0; index <= at; index += 1) {
        _pending.removeFirst();
      }

      return false;
    }

    _pending.clear();

    return value != fieldText;
  }
}

/// The bullet a hidden password shows each character as, the platform's
/// password mask.
const String passwordMask = '•';

/// What a field tells accessibility its text is: a hidden password as one
/// bullet per character, so no service reads the password while it is hidden;
/// else `null`, the text itself.
String? spokenFieldText(String text, {required bool hidden}) =>
    hidden ? passwordMask * text.length : null;
