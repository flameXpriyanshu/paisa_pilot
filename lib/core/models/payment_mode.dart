import '../strings.dart';

/// How the user paid. [label] is the English value the API uses;
/// [displayName] is what the screen shows, in the app language.
enum PaymentMode {
  upi('UPI'),
  card('Card'),
  cash('Cash'),
  other('Other');

  const PaymentMode(this.label);

  final String label;

  /// The name on screen, e.g. "Cash" or "नकद".
  String get displayName => switch (this) {
    upi => Strings.paymentUpi,
    card => Strings.paymentCard,
    cash => Strings.paymentCash,
    other => Strings.paymentOther,
  };

  /// Parses the API value; returns null for unknown or missing values.
  static PaymentMode? fromApi(String? value) {
    for (final mode in values) {
      if (mode.label == value) return mode;
    }
    return null;
  }
}
