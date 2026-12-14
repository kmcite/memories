#pragma once

#include <flutter/encodable_value.h>

#include <functional>
#include <optional>
#include <string>

#include "preferences_api.g.h"

namespace memories {

class PreferencesHost final : public memories_preferences::PreferencesApi {
 public:
  void Get(
      const std::string& key,
      std::function<void(memories_preferences::ErrorOr<std::optional<std::string>>)>
          result) override;

  void Set(
      const std::string& key,
      const std::string& value,
      std::function<void(std::optional<memories_preferences::FlutterError> reply)>
          result) override;

  void Remove(
      const std::string& key,
      std::function<void(std::optional<memories_preferences::FlutterError> reply)>
          result) override;

  void ContainsKey(
      const std::string& key,
      std::function<void(memories_preferences::ErrorOr<bool> reply)> result)
      override;
};

}  // namespace memories