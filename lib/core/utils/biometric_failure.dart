import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// True when a biometric failure should leave the PIN screen quiet.
///
/// local_auth 3 removed native error dialogs (the old useErrorDialogs
/// default). These codes match the old silent PlatformException cases
/// (UserCancel, NotAvailable) plus cancel-like outcomes that are not a
/// failed attempt: the user asked for the on-screen PIN, or the system
/// cancelled the prompt.
bool localAuthFailureIsSilent(LocalAuthException e) {
  switch (e.code) {
    case LocalAuthExceptionCode.userCanceled:
    case LocalAuthExceptionCode.noBiometricHardware:
    case LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable:
    case LocalAuthExceptionCode.systemCanceled:
    case LocalAuthExceptionCode.userRequestedFallback:
      return true;
    default:
      return false;
  }
}

/// local_auth_android 2.x reports a non-FragmentActivity host as
/// LocalAuthExceptionCode.uiUnavailable with this phrase in the
/// description. The old channel code was no_fragment_activity.
bool localAuthFailureIsFragmentActivity(LocalAuthException e) {
  return e.code == LocalAuthExceptionCode.uiUnavailable &&
      (e.description?.contains('FragmentActivity') ?? false);
}

bool platformAuthFailureIsSilent(PlatformException e) {
  return e.code == 'NotAvailable' || e.code == 'UserCancel';
}
