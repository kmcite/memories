#include "preferences_service.h"

#include <ShlObj.h>
#include <windows.h>

#include <filesystem>
#include <fstream>
#include <mutex>
#include <sstream>
#include <stdexcept>
#include <string>
#include <unordered_map>

#include "platform_text.h"

namespace memories {
namespace {

using memories_preferences::ErrorOr;
using memories_preferences::FlutterError;
using platform::Utf8ToWide;
using platform::WideToUtf8;

std::string EscapeJson(const std::string& input) {
  std::string out;
  out.reserve(input.size() + 8);
  for (const char ch : input) {
    switch (ch) {
      case '\\':
        out += "\\\\";
        break;
      case '"':
        out += "\\\"";
        break;
      case '\n':
        out += "\\n";
        break;
      case '\r':
        out += "\\r";
        break;
      case '\t':
        out += "\\t";
        break;
      default:
        out += ch;
        break;
    }
  }
  return out;
}

std::string UnescapeJson(const std::string& input) {
  std::string out;
  out.reserve(input.size());
  for (size_t i = 0; i < input.size(); ++i) {
    const char ch = input[i];
    if (ch != '\\' || i + 1 >= input.size()) {
      out += ch;
      continue;
    }
  const char next = input[++i];
    switch (next) {
      case '\\':
        out += '\\';
        break;
      case '"':
        out += '"';
        break;
      case 'n':
        out += '\n';
        break;
      case 'r':
        out += '\r';
        break;
      case 't':
        out += '\t';
        break;
      default:
        out += next;
        break;
    }
  }
  return out;
}

class PreferencesStore {
 public:
  static PreferencesStore& Instance() {
    static PreferencesStore store;
    return store;
  }

  std::optional<std::string> Get(const std::string& key) {
    std::lock_guard<std::mutex> lock(mutex_);
    EnsureLoaded();
    const auto it = values_.find(key);
    if (it == values_.end()) return std::nullopt;
    return it->second;
  }

  void Set(const std::string& key, const std::string& value) {
    std::lock_guard<std::mutex> lock(mutex_);
    EnsureLoaded();
    values_[key] = value;
    Persist();
  }

  void Remove(const std::string& key) {
    std::lock_guard<std::mutex> lock(mutex_);
    EnsureLoaded();
    values_.erase(key);
    Persist();
  }

  bool ContainsKey(const std::string& key) {
    std::lock_guard<std::mutex> lock(mutex_);
    EnsureLoaded();
    return values_.find(key) != values_.end();
  }

 private:
  void EnsureLoaded() {
    if (loaded_) return;
    ResolvePath();
    Load();
    loaded_ = true;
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
    if (ec) throw std::runtime_error("Cannot create preferences directory");
    file_path_ = WideToUtf8((dir / L"preferences.json").wstring());
  }

  void Load() {
    values_.clear();
    std::ifstream in(file_path_, std::ios::binary);
    if (!in.is_open()) return;
    std::stringstream buffer;
    buffer << in.rdbuf();
    const std::string json = buffer.str();
    if (json.empty() || json.front() != '{') return;
    size_t pos = 1;
    while (pos < json.size()) {
      while (pos < json.size() && (json[pos] == ' ' || json[pos] == ',')) {
        ++pos;
      }
      if (pos >= json.size() || json[pos] == '}') break;
      if (json[pos] != '"') break;
      ++pos;
      const size_t key_start = pos;
      while (pos < json.size() && json[pos] != '"') {
        if (json[pos] == '\\') ++pos;
        ++pos;
      }
      const std::string key = UnescapeJson(json.substr(key_start, pos - key_start));
      ++pos;
      while (pos < json.size() && json[pos] != ':') ++pos;
      ++pos;
      while (pos < json.size() && json[pos] == ' ') ++pos;
      if (pos >= json.size() || json[pos] != '"') break;
      ++pos;
      const size_t value_start = pos;
      while (pos < json.size() && json[pos] != '"') {
        if (json[pos] == '\\') ++pos;
        ++pos;
      }
      const std::string value =
          UnescapeJson(json.substr(value_start, pos - value_start));
      ++pos;
      values_[key] = value;
    }
  }

  void Persist() {
    std::ostringstream out;
    out << '{';
    bool first = true;
    for (const auto& entry : values_) {
      if (!first) out << ',';
      first = false;
      out << '"' << EscapeJson(entry.first) << "\":\""
          << EscapeJson(entry.second) << '"';
    }
    out << '}';
    const std::string payload = out.str();
    const auto wide_path = Utf8ToWide(file_path_);
    std::ofstream file(wide_path, std::ios::binary | std::ios::trunc);
    if (!file.is_open()) {
      throw std::runtime_error("Cannot write preferences file");
    }
    file.write(payload.data(), static_cast<std::streamsize>(payload.size()));
    file.flush();
  }

  std::mutex mutex_;
  bool loaded_ = false;
  std::string file_path_;
  std::unordered_map<std::string, std::string> values_;
};

FlutterError ToFlutterError(const std::exception& error) {
  return FlutterError("preferences-error", error.what());
}

}  // namespace

void PreferencesHost::Get(
    const std::string& key,
    std::function<void(ErrorOr<std::optional<std::string>>)> result) {
  try {
    result(ErrorOr<std::optional<std::string>>(
        PreferencesStore::Instance().Get(key)));
  } catch (const std::exception& error) {
    result(ToFlutterError(error));
  }
}

void PreferencesHost::Set(
    const std::string& key,
    const std::string& value,
    std::function<void(std::optional<FlutterError> reply)> result) {
  try {
    PreferencesStore::Instance().Set(key, value);
    result(std::nullopt);
  } catch (const std::exception& error) {
    result(ToFlutterError(error));
  }
}

void PreferencesHost::Remove(
    const std::string& key,
    std::function<void(std::optional<FlutterError> reply)> result) {
  try {
    PreferencesStore::Instance().Remove(key);
    result(std::nullopt);
  } catch (const std::exception& error) {
    result(ToFlutterError(error));
  }
}

void PreferencesHost::ContainsKey(
    const std::string& key,
    std::function<void(ErrorOr<bool> reply)> result) {
  try {
    result(ErrorOr<bool>(PreferencesStore::Instance().ContainsKey(key)));
  } catch (const std::exception& error) {
    result(ToFlutterError(error));
  }
}

}  // namespace memories