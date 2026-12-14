#include "biometric_lock_service.h"

#include <windows.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Security.Credentials.UI.h>
#include <winrt/base.h>

#include "platform_text.h"

namespace memories {
namespace {

using memories_biometric::BiometricLockStatus;
using memories_biometric::ErrorOr;
using memories_biometric::FlutterError;

BiometricLockStatus ToStatus(
    winrt::Windows::Security::Credentials::UI::UserConsentVerifierAvailability
        availability) {
  switch (availability) {
    case winrt::Windows::Security::Credentials::UI::
        UserConsentVerifierAvailability::Available:
      return BiometricLockStatus(true, true);
    case winrt::Windows::Security::Credentials::UI::
        UserConsentVerifierAvailability::NotConfiguredForUser:
      return BiometricLockStatus(true, false);
    case winrt::Windows::Security::Credentials::UI::
        UserConsentVerifierAvailability::DeviceNotPresent:
    case winrt::Windows::Security::Credentials::UI::
        UserConsentVerifierAvailability::DisabledByPolicy:
    case winrt::Windows::Security::Credentials::UI::
        UserConsentVerifierAvailability::DeviceBusy:
    default:
      return BiometricLockStatus(false, false);
  }
}

FlutterError ToFlutterError(const winrt::hresult_error& error) {
  return FlutterError("biometric-error",
                      winrt::to_string(error.message()));
}

}  // namespace

void BiometricLockHost::GetStatus(
    std::function<void(ErrorOr<BiometricLockStatus>)> result) {
  try {
    winrt::init_apartment(winrt::apartment_type::multi_threaded);
    const auto availability =
        winrt::Windows::Security::Credentials::UI::UserConsentVerifier::
            CheckAvailabilityAsync()
                .get();
    result(ToStatus(availability));
  } catch (const winrt::hresult_error& error) {
    result(ToFlutterError(error));
  } catch (...) {
    result(FlutterError("biometric-error", "Failed to query biometrics"));
  }
}

void BiometricLockHost::Authenticate(
    const std::string& reason,
    std::function<void(ErrorOr<bool> reply)> result) {
  try {
    winrt::init_apartment(winrt::apartment_type::multi_threaded);
    const auto availability =
        winrt::Windows::Security::Credentials::UI::UserConsentVerifier::
            CheckAvailabilityAsync()
                .get();
    if (availability != winrt::Windows::Security::Credentials::UI::
                            UserConsentVerifierAvailability::Available) {
      result(false);
      return;
    }

    const std::wstring prompt = reason.empty()
                                    ? L"Unlock Memories"
                                    : platform::Utf8ToWide(reason);
    const auto verification =
        winrt::Windows::Security::Credentials::UI::UserConsentVerifier::
            RequestVerificationAsync(prompt)
                .get();
    result(verification ==
           winrt::Windows::Security::Credentials::UI::
               UserConsentVerificationResult::Verified);
  } catch (const winrt::hresult_error& error) {
    result(ToFlutterError(error));
  } catch (...) {
    result(FlutterError("biometric-error", "Authentication failed"));
  }
}

}  // namespace memories