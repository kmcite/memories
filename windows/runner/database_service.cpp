#include "database_service.h"

#include <winsqlite/winsqlite3.h>

#include <ShlObj.h>
#include <objbase.h>

#include <any>
#include <chrono>
#include <filesystem>
#include <mutex>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

#include "platform_text.h"

namespace memories {
namespace {

using memories_database::DatabaseDocument;
using memories_database::ErrorOr;
using memories_database::FlutterError;
using platform::WideToUtf8;

int64_t NowMillis() {
  return std::chrono::duration_cast<std::chrono::milliseconds>(
             std::chrono::system_clock::now().time_since_epoch())
      .count();
}

void Check(int rc, sqlite3* db, const char* context) {
  if (rc == SQLITE_OK || rc == SQLITE_DONE || rc == SQLITE_ROW) return;
  const char* message = db ? sqlite3_errmsg(db) : "sqlite unavailable";
  throw std::runtime_error(std::string(context) + ": " + message);
}

class DatabaseStore {
 public:
  static DatabaseStore& Instance() {
    static DatabaseStore store;
    return store;
  }

  void Initialize() {
    std::lock_guard<std::mutex> lock(mutex_);
    EnsureOpen();
  }

  std::vector<std::pair<std::string, std::string>> GetAll(
      const std::string& collection) {
    std::lock_guard<std::mutex> lock(mutex_);
    EnsureOpen();
    sqlite3_stmt* stmt = Prepare(
        "SELECT id, data FROM records WHERE collection = ? "
        "ORDER BY updated_at DESC, id;");
    BindText(stmt, 1, collection);
    std::vector<std::pair<std::string, std::string>> rows;
    while (sqlite3_step(stmt) == SQLITE_ROW) {
      rows.emplace_back(ColumnText(stmt, 0), ColumnText(stmt, 1));
    }
    Check(sqlite3_errcode(db_), db_, "get all");
    sqlite3_finalize(stmt);
    return rows;
  }

  std::optional<std::pair<std::string, std::string>> Get(
      const std::string& collection, const std::string& id) {
    std::lock_guard<std::mutex> lock(mutex_);
    EnsureOpen();
    sqlite3_stmt* stmt = Prepare(
        "SELECT id, data FROM records WHERE collection = ? AND id = ?;");
    BindText(stmt, 1, collection);
    BindText(stmt, 2, id);
    std::optional<std::pair<std::string, std::string>> row;
    if (sqlite3_step(stmt) == SQLITE_ROW) {
      row = std::make_pair(ColumnText(stmt, 0), ColumnText(stmt, 1));
    }
    Check(sqlite3_errcode(db_), db_, "get");
    sqlite3_finalize(stmt);
    return row;
  }

  std::string Put(const std::string& collection, const std::string& id,
                  const std::string& data_json) {
    std::lock_guard<std::mutex> lock(mutex_);
    EnsureOpen();
    Upsert(collection, id, data_json);
    return id;
  }

  std::vector<std::string> PutMany(
      const std::string& collection,
      const std::vector<std::pair<std::string, std::string>>& documents) {
    std::lock_guard<std::mutex> lock(mutex_);
    EnsureOpen();
    Exec("BEGIN IMMEDIATE;");
    sqlite3_stmt* stmt = nullptr;
    try {
      stmt = Prepare(
          "INSERT INTO records (collection, id, data, updated_at) "
          "VALUES (?, ?, ?, ?) "
          "ON CONFLICT(collection, id) DO UPDATE SET "
          "data = excluded.data, updated_at = excluded.updated_at;");
      for (const auto& [id, data] : documents) {
        sqlite3_reset(stmt);
        sqlite3_clear_bindings(stmt);
        BindText(stmt, 1, collection);
        BindText(stmt, 2, id);
        BindText(stmt, 3, data);
        sqlite3_bind_int64(stmt, 4, NowMillis());
        Check(sqlite3_step(stmt), db_, "put many step");
      }
      sqlite3_finalize(stmt);
      stmt = nullptr;
      Exec("COMMIT;");
    } catch (...) {
      if (stmt != nullptr) sqlite3_finalize(stmt);
      sqlite3_exec(db_, "ROLLBACK;", nullptr, nullptr, nullptr);
      throw;
    }
    std::vector<std::string> ids;
    ids.reserve(documents.size());
    for (const auto& [id, data] : documents) ids.push_back(id);
    return ids;
  }

  void Remove(const std::string& collection, const std::string& id) {
    std::lock_guard<std::mutex> lock(mutex_);
    EnsureOpen();
    sqlite3_stmt* stmt = Prepare(
        "DELETE FROM records WHERE collection = ? AND id = ?;");
    BindText(stmt, 1, collection);
    BindText(stmt, 2, id);
    Check(sqlite3_step(stmt), db_, "remove step");
    sqlite3_finalize(stmt);
  }

  void RemoveMany(const std::string& collection,
                  const std::vector<std::string>& ids) {
    if (ids.empty()) return;
    std::lock_guard<std::mutex> lock(mutex_);
    EnsureOpen();
    Exec("BEGIN IMMEDIATE;");
    sqlite3_stmt* stmt = nullptr;
    try {
      stmt = Prepare(
          "DELETE FROM records WHERE collection = ? AND id = ?;");
      for (const auto& id : ids) {
        sqlite3_reset(stmt);
        sqlite3_clear_bindings(stmt);
        BindText(stmt, 1, collection);
        BindText(stmt, 2, id);
        Check(sqlite3_step(stmt), db_, "remove many step");
      }
      sqlite3_finalize(stmt);
      stmt = nullptr;
      Exec("COMMIT;");
    } catch (...) {
      if (stmt != nullptr) sqlite3_finalize(stmt);
      sqlite3_exec(db_, "ROLLBACK;", nullptr, nullptr, nullptr);
      throw;
    }
  }

  void RemoveAll(const std::string& collection) {
    std::lock_guard<std::mutex> lock(mutex_);
    EnsureOpen();
    sqlite3_stmt* stmt = Prepare(
        "DELETE FROM records WHERE collection = ?;");
    BindText(stmt, 1, collection);
    Check(sqlite3_step(stmt), db_, "clear step");
    sqlite3_finalize(stmt);
  }

 private:
  DatabaseStore() = default;

  void EnsureOpen() {
    if (db_ != nullptr) return;
    if (db_path_.empty()) ResolvePath();
    const int rc = sqlite3_open_v2(
        db_path_.c_str(), &db_,
        SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX,
        nullptr);
    if (rc != SQLITE_OK) {
      const std::string message =
          db_ ? sqlite3_errmsg(db_) : "cannot open database";
      if (db_ != nullptr) {
        sqlite3_close(db_);
        db_ = nullptr;
      }
      throw std::runtime_error("open database: " + message);
    }
    Exec("PRAGMA busy_timeout = 5000;");
    Exec("PRAGMA journal_mode = WAL;");
    Exec("PRAGMA synchronous = NORMAL;");
    Exec(
        "CREATE TABLE IF NOT EXISTS records ("
        "collection TEXT NOT NULL,"
        "id TEXT NOT NULL,"
        "data TEXT NOT NULL,"
        "updated_at INTEGER NOT NULL,"
        "PRIMARY KEY (collection, id));");
    Exec(
        "CREATE INDEX IF NOT EXISTS idx_records_collection_updated "
        "ON records(collection, updated_at DESC);");
  }

  void ResolvePath() {
    PWSTR raw_path = nullptr;
    if (FAILED(SHGetKnownFolderPath(FOLDERID_LocalAppData, 0, nullptr,
                                    &raw_path))) {
      throw std::runtime_error("Cannot resolve LocalAppData folder");
    }
    const std::wstring root(raw_path);
    CoTaskMemFree(raw_path);
    const std::filesystem::path dir =
        std::filesystem::path(root) / L"memories";
    std::error_code ec;
    std::filesystem::create_directories(dir, ec);
    if (ec) throw std::runtime_error("Cannot create database directory");
    db_path_ = WideToUtf8((dir / L"memories.db").wstring());
  }

  void Exec(const std::string& sql) {
    char* error = nullptr;
    const int rc = sqlite3_exec(db_, sql.c_str(), nullptr, nullptr, &error);
    if (rc != SQLITE_OK) {
      const std::string message = error ? error : sqlite3_errmsg(db_);
      sqlite3_free(error);
      throw std::runtime_error(sql + ": " + message);
    }
  }

  sqlite3_stmt* Prepare(const std::string& sql) {
    sqlite3_stmt* stmt = nullptr;
    const int rc =
        sqlite3_prepare_v2(db_, sql.c_str(), -1, &stmt, nullptr);
    if (rc != SQLITE_OK) {
      throw std::runtime_error(std::string("prepare failed: ") +
                               sqlite3_errmsg(db_));
    }
    return stmt;
  }

  void BindText(sqlite3_stmt* stmt, int index, const std::string& value) {
    sqlite3_bind_text(stmt, index, value.c_str(), -1, SQLITE_TRANSIENT);
  }

  void StepDone(sqlite3_stmt* stmt, const char* context) {
    Check(sqlite3_step(stmt), db_, context);
  }

  std::string ColumnText(sqlite3_stmt* stmt, int column) {
    const auto* text = sqlite3_column_text(stmt, column);
    return text ? reinterpret_cast<const char*>(text) : "";
  }

  void Upsert(const std::string& collection, const std::string& id,
              const std::string& data_json) {
    sqlite3_stmt* stmt = Prepare(
        "INSERT INTO records (collection, id, data, updated_at) "
        "VALUES (?, ?, ?, ?) "
        "ON CONFLICT(collection, id) DO UPDATE SET "
        "data = excluded.data, updated_at = excluded.updated_at;");
    BindText(stmt, 1, collection);
    BindText(stmt, 2, id);
    BindText(stmt, 3, data_json);
    sqlite3_bind_int64(stmt, 4, NowMillis());
    StepDone(stmt, "upsert step");
    sqlite3_finalize(stmt);
  }

  std::mutex mutex_;
  sqlite3* db_ = nullptr;
  std::string db_path_;
};

FlutterError ToFlutterError(const std::exception& error) {
  return FlutterError("database-error", error.what());
}

}  // namespace

void DatabaseHost::Open(
    std::function<void(std::optional<FlutterError>)> result) {
  try {
    DatabaseStore::Instance().Initialize();
    result(std::nullopt);
  } catch (const std::exception& error) {
    result(ToFlutterError(error));
  }
}

void DatabaseHost::Get(
    const std::string& collection, const std::string& id,
    std::function<void(
        ErrorOr<std::optional<DatabaseDocument>>)>
        result) {
  try {
    const auto row = DatabaseStore::Instance().Get(collection, id);
    if (!row.has_value()) {
      result(ErrorOr<std::optional<DatabaseDocument>>(
          std::optional<DatabaseDocument>{}));
      return;
    }
    result(ErrorOr<std::optional<DatabaseDocument>>(
        std::optional<DatabaseDocument>(
            DatabaseDocument(row->first, row->second))));
  } catch (const std::exception& error) {
    result(ErrorOr<std::optional<DatabaseDocument>>(ToFlutterError(error)));
  }
}

void DatabaseHost::GetAll(
    const std::string& collection,
    std::function<void(ErrorOr<flutter::EncodableList>)> result) {
  try {
    flutter::EncodableList documents;
    for (const auto& [id, data] :
         DatabaseStore::Instance().GetAll(collection)) {
      documents.push_back(flutter::EncodableValue(
          flutter::CustomEncodableValue(DatabaseDocument(id, data))));
    }
    result(ErrorOr<flutter::EncodableList>(documents));
  } catch (const std::exception& error) {
    result(ErrorOr<flutter::EncodableList>(ToFlutterError(error)));
  }
}

void DatabaseHost::Put(
    const std::string& collection, const std::string& id,
    const std::string& data_json,
    std::function<void(ErrorOr<std::string>)> result) {
  try {
    result(ErrorOr<std::string>(
        DatabaseStore::Instance().Put(collection, id, data_json)));
  } catch (const std::exception& error) {
    result(ErrorOr<std::string>(ToFlutterError(error)));
  }
}

void DatabaseHost::PutMany(
    const std::string& collection, const flutter::EncodableList& documents,
    std::function<void(ErrorOr<flutter::EncodableList>)> result) {
  try {
    std::vector<std::pair<std::string, std::string>> items;
    items.reserve(documents.size());
    for (const auto& item : documents) {
      const auto* custom =
          std::get_if<flutter::CustomEncodableValue>(&item);
      if (custom == nullptr ||
          custom->type() != typeid(DatabaseDocument)) {
        result(ErrorOr<flutter::EncodableList>(
            FlutterError("bad-args", "Invalid document in putMany")));
        return;
      }
      const auto& document =
          std::any_cast<const DatabaseDocument&>(*custom);
      items.emplace_back(document.id(), document.data_json());
    }
    flutter::EncodableList ids;
    for (const auto& id :
         DatabaseStore::Instance().PutMany(collection, items)) {
      ids.push_back(flutter::EncodableValue(id));
    }
    result(ErrorOr<flutter::EncodableList>(ids));
  } catch (const std::exception& error) {
    result(ErrorOr<flutter::EncodableList>(ToFlutterError(error)));
  }
}

void DatabaseHost::Remove(
    const std::string& collection, const std::string& id,
    std::function<void(std::optional<FlutterError>)> result) {
  try {
    DatabaseStore::Instance().Remove(collection, id);
    result(std::nullopt);
  } catch (const std::exception& error) {
    result(ToFlutterError(error));
  }
}

void DatabaseHost::RemoveMany(
    const std::string& collection, const flutter::EncodableList& ids,
    std::function<void(std::optional<FlutterError>)> result) {
  try {
    std::vector<std::string> values;
    values.reserve(ids.size());
    for (const auto& item : ids) {
      values.push_back(std::get<std::string>(item));
    }
    DatabaseStore::Instance().RemoveMany(collection, values);
    result(std::nullopt);
  } catch (const std::exception& error) {
    result(ToFlutterError(error));
  }
}

void DatabaseHost::RemoveAll(
    const std::string& collection,
    std::function<void(std::optional<FlutterError>)> result) {
  try {
    DatabaseStore::Instance().RemoveAll(collection);
    result(std::nullopt);
  } catch (const std::exception& error) {
    result(ToFlutterError(error));
  }
}

}  // namespace memories
