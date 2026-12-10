import 'canopy_account_types.dart';
import 'form_value.dart';

const String _tab = 'tab';
const String _edited = 'edited';
const String _firstName = 'firstName';
const String _lastName = 'lastName';
const String _profile = 'profile';

/// What of the account form survives the app's process being ended: the
/// section it was on, and the profile's edits not yet saved (the names and
/// the answers). A change screen reopens on the security settings, as the
/// proof it held does not survive; no password, code or key is ever saved.
class SavedAccount extends FormValue {
  /// The form on [tab], with the profile's edits when [edited].
  const SavedAccount(
    this.tab, {
    this.edited = false,
    this.firstName = '',
    this.lastName = '',
    this.profile = const {},
  });

  /// The saved values [map] holds, as [toMap] wrote them; `null` when it
  /// names no section the form knows.
  static SavedAccount? fromMap(Map<Object?, Object?> map) {
    T? read<T>(String key) {
      final value = map[key];

      return value is T ? value : null;
    }

    final saved = read<String>(_tab);
    final tab = CanopyAccountStart.values
        .where((it) => it.name == saved)
        .firstOrNull;

    if (tab == null) {
      return null;
    }

    final profile = read<Map<Object?, Object?>>(_profile) ?? const {};

    return SavedAccount(
      tab,
      edited: read<bool>(_edited) ?? false,
      firstName: read<String>(_firstName) ?? '',
      lastName: read<String>(_lastName) ?? '',
      profile: {
        for (final MapEntry(:key, :value) in profile.entries)
          if (key is String && value is String) key: value,
      },
    );
  }

  /// The section.
  final CanopyAccountStart tab;

  /// The person had edited the profile since it was drawn.
  final bool edited;

  /// The first name typed on the profile.
  final String firstName;

  /// The last name typed on the profile.
  final String lastName;

  /// The answers typed on the profile, by key.
  final Map<String, String> profile;

  /// These values as strings, flags and a map of strings, for a restoration
  /// bucket.
  Map<String, Object> toMap() => {
    _tab: tab.name,
    if (edited) ...{
      _edited: true,
      _firstName: firstName,
      _lastName: lastName,
      _profile: Map<String, String>.of(profile),
    },
  };

  @override
  List<Object?> get props => [tab, edited, firstName, lastName, profile];
}
