/// A signature-login failure whose [message] is safe to show the user.
class SignatureLoginException implements Exception {
  const SignatureLoginException(this.message);

  final String message;

  @override
  String toString() => message;
}
