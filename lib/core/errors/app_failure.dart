/// A user-friendly error. The domain/data layers throw this; the UI only shows [message].
class AppFailure implements Exception {
  const AppFailure(this.message, {this.code});

  final String message;

  /// Machine-readable code, e.g. `ai-consent-required` or `reauth-required`.
  final String? code;

  static const String consentRequired = 'ai-consent-required';
  static const String reauthRequired = 'reauth-required';

  @override
  String toString() => message;
}
