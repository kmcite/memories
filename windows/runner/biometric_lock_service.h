#pragma once

#include <flutter/encodable_value.h>

#include <functional>
#include <string>

#include "biometric_lock_api.g.h"

namespace memories {

class BiometricLockHost final : public memories_biometric::BiometricLockApi {
 public:
  void GetStatus(std::function<void(memories_biometric::ErrorOr<
                                     memories_biometric::BiometricLockStatus>)>
                    result) override;

  void Authenticate(
      const std::string& reason,
      std::function<void(memories_biometric::ErrorOr<bool> reply)> result)
      override;
};

}  // namespace memories