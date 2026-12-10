import 'package:flutter/foundation.dart';

/// A value compared by what [props] lists, lists and maps inside it compared
/// item by item, so two screens or two states built the same way are equal.
@immutable
abstract class FormValue {
  /// A value; its subclass names what it is compared by.
  const FormValue();

  /// What two values of the same type are compared by.
  List<Object?> get props;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FormValue &&
          other.runtimeType == runtimeType &&
          deepEquals(other.props, props);

  @override
  int get hashCode => deepHash(props);
}

/// Whether [a] and [b] are equal, lists and maps compared item by item.
bool deepEquals(Object? a, Object? b) {
  if (a is List && b is List) {
    if (a.length != b.length) {
      return false;
    }

    for (var index = 0; index < a.length; index += 1) {
      if (!deepEquals(a[index], b[index])) {
        return false;
      }
    }

    return true;
  }

  if (a is Map && b is Map) {
    if (a.length != b.length) {
      return false;
    }

    for (final key in a.keys) {
      if (!b.containsKey(key) || !deepEquals(a[key], b[key])) {
        return false;
      }
    }

    return true;
  }

  return a == b;
}

/// A hash that agrees with [deepEquals].
int deepHash(Object? value) {
  if (value is List) {
    return Object.hashAll(value.map(deepHash));
  }

  if (value is Map) {
    return Object.hashAllUnordered(
      value.entries.map(
        (entry) => Object.hash(deepHash(entry.key), deepHash(entry.value)),
      ),
    );
  }

  return value.hashCode;
}

/// What a `copyWith` parameter holds when it was not given, so `null` can be
/// given to clear a field.
const Object unset = _Unset();

class _Unset {
  const _Unset();
}

/// [given] when it was given to a `copyWith`, else [current].
T kept<T>(Object? given, T current) =>
    identical(given, unset) ? current : given as T;
