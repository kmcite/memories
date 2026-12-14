#pragma once

#include <flutter/encodable_value.h>

#include <functional>
#include <optional>
#include <string>

#include "database_api.g.h"

namespace memories {

class DatabaseHost final : public memories_database::DatabaseApi {
 public:
  void Open(
      std::function<void(std::optional<memories_database::FlutterError> reply)>
          result) override;
  void Get(
      const std::string& collection,
      const std::string& id,
      std::function<void(memories_database::ErrorOr<
                         std::optional<memories_database::DatabaseDocument>>)>
          result) override;
  void GetAll(
      const std::string& collection,
      std::function<void(memories_database::ErrorOr<
                         ::flutter::EncodableList>)> result) override;
  void Put(
      const std::string& collection,
      const std::string& id,
      const std::string& data_json,
      std::function<void(memories_database::ErrorOr<std::string>)> result)
      override;
  void PutMany(
      const std::string& collection,
      const ::flutter::EncodableList& documents,
      std::function<void(memories_database::ErrorOr<
                         ::flutter::EncodableList>)> result) override;
  void Remove(
      const std::string& collection,
      const std::string& id,
      std::function<void(std::optional<memories_database::FlutterError> reply)>
          result) override;
  void RemoveMany(
      const std::string& collection,
      const ::flutter::EncodableList& ids,
      std::function<void(std::optional<memories_database::FlutterError> reply)>
          result) override;
  void RemoveAll(
      const std::string& collection,
      std::function<void(std::optional<memories_database::FlutterError> reply)>
          result) override;
};

}  // namespace memories