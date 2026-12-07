import 'dart:async';

import 'package:dio/dio.dart';

import '../api/api_client.dart';
import '../crypto/crypto_service.dart';
import '../utils/l10n_lookup.dart';

/// A signature-login failure whose [message] is safe to show the user.
class SignatureLoginException implements Exception {
  const SignatureLoginException(this.message);

  final String message;

  @override
  String toString() => message;
}

enum _SignatureFailure { twoFactor, invalidOtp, inactive, unrecognized, other }

/// Classify a failed signature login.
///
/// Order is inactive_account, then invalid_otp, then a 401 whose message
/// contains "two". Password login treats any message containing "token" as a
/// fresh prompt, which would misread invalid_otp_token. This check does not.
_SignatureFailure _classify(DioException error) {
  final status = error.response?.statusCode;
  final data = error.response?.data;
  final message =
      (data is Map ? data['message']?.toString() : '')?.toLowerCase() ?? '';
  if (status == 401) {
    if (message.contains('inactive_account')) {
      return _SignatureFailure.inactive;
    }
    if (message.contains('invalid_otp')) return _SignatureFailure.invalidOtp;
    if (message.contains('two')) return _SignatureFailure.twoFactor;
    return _SignatureFailure.unrecognized;
  }
  if (status == 404) return _SignatureFailure.unrecognized;
  return _SignatureFailure.other;
}

/// Posts one signature login, and repeats it when the server asks for a code.
///
/// The server consumes the nonce before it checks the second factor or
/// whether the account is activated, so every attempt is a new challenge.
/// Older servers ignore an optional token and never return
/// `two_factor_required`, so this is a single request against them.
///
/// [requestTotp] is called with `wrongCode: true` only after `invalid_otp_token`.
/// A null or blank answer, including a missing callback, throws the enter-code
/// or invalid-code message.
Future<AuthResponse> loginWithSignature({
  required ApiClient client,
  required CryptoService crypto,
  required String fingerprint,
  required String Function(String message) sign,
  Future<String?> Function({required bool wrongCode})? requestTotp,
}) async {
  String? token;
  while (true) {
    final challenge = crypto.createSignatureLoginChallenge(fingerprint);
    try {
      return await client.auth.signatureLogin(
        fingerprint: fingerprint,
        signature: sign(challenge.message),
        timestamp: challenge.timestamp,
        nonce: challenge.nonce,
        token: token,
      );
    } on DioException catch (error) {
      final failure = _classify(error);
      if (failure == _SignatureFailure.inactive) {
        // Password login shows this same string for an inactive account.
        throw SignatureLoginException(ambientL10n.authInvalidCredentials);
      }
      if (failure == _SignatureFailure.twoFactor ||
          failure == _SignatureFailure.invalidOtp) {
        final wrongCode = failure == _SignatureFailure.invalidOtp;
        final typed =
            (requestTotp == null
                    ? null
                    : await requestTotp(wrongCode: wrongCode))
                ?.trim();
        if (typed == null || typed.isEmpty) {
          throw SignatureLoginException(
            wrongCode
                ? ambientL10n.authInvalidTfaCode
                : ambientL10n.authEnterTfaCode,
          );
        }
        token = typed;
        continue;
      }
      rethrow;
    }
  }
}

/// The code field's completer, shared by the key-login and unlock screens.
/// The screen still owns the field and the copy.
class TotpPrompt {
  Completer<String?>? _pending;

  bool get isWaiting => _pending != null && !_pending!.isCompleted;

  Future<String?> ask() {
    final previous = _pending;
    if (previous != null && !previous.isCompleted) {
      previous.complete(null);
    }
    final next = Completer<String?>();
    _pending = next;
    return next.future;
  }

  void submit(String code) {
    final pending = _pending;
    if (pending == null || pending.isCompleted) return;
    pending.complete(code);
  }

  void cancel() {
    final pending = _pending;
    if (pending != null && !pending.isCompleted) {
      pending.complete(null);
    }
    _pending = null;
  }
}
