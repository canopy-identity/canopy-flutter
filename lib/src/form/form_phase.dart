import 'form_value.dart';
import 'screens.dart';

/// What the form draws before it has a screen, and once it has one.
sealed class FormPhase extends FormValue {
  const FormPhase();
}

/// The configuration, words and look are being read.
final class FormLoading extends FormPhase {
  /// Being read.
  const FormLoading();

  @override
  List<Object?> get props => const [];
}

/// The first load failed.
final class FormFailed extends FormPhase {
  /// Failed with [failure].
  const FormFailed(this.failure);

  /// What the failed-load screen shows.
  final LoadFailure failure;

  @override
  List<Object?> get props => [failure];
}

/// The form has a screen.
final class FormReady extends FormPhase {
  /// Ready.
  const FormReady();

  @override
  List<Object?> get props => const [];
}
