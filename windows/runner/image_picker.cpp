#include "image_picker.h"

#include <flutter/encodable_value.h>

#include <objbase.h>
#include <shobjidl.h>
#include <windows.h>

#include <filesystem>
#include <fstream>
#include <iterator>
#include <string>
#include <vector>

#include "platform_text.h"

namespace memories {
namespace {

using platform::WideToUtf8;

bool ReadFileBytes(const std::wstring& path, std::vector<uint8_t>& bytes) {
  std::ifstream input;
  input.open(std::filesystem::path(path), std::ios::binary);
  if (!input) return false;
  bytes.assign(std::istreambuf_iterator<char>(input),
               std::istreambuf_iterator<char>());
  return true;
}

}  // namespace

void ImagePickerHost::PickImages(
    const ImageSource& source,
    bool allow_multiple,
    std::function<void(ErrorOr<::flutter::EncodableList> reply)> result) {
  if (source == ImageSource::kGallery) {
    result(PickFromGallery(allow_multiple));
    return;
  }
  result(FlutterError("unsupported", "Camera capture is not available on Windows"));
}

ErrorOr<::flutter::EncodableList> ImagePickerHost::PickFromGallery(
    bool allow_multiple) {
  const HRESULT init_hr = CoInitializeEx(
      nullptr, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE);
  const bool uninitialize = SUCCEEDED(init_hr) && init_hr != S_FALSE;

  IFileOpenDialog* dialog = nullptr;
  HRESULT hr = CoCreateInstance(CLSID_FileOpenDialog, nullptr, CLSCTX_ALL,
                                IID_PPV_ARGS(&dialog));
  if (FAILED(hr) || dialog == nullptr) {
    if (uninitialize) CoUninitialize();
    return FlutterError("picker-error", "Could not create file dialog");
  }

  DWORD options = 0;
  dialog->GetOptions(&options);
  options |= FOS_FILEMUSTEXIST | FOS_PATHMUSTEXIST;
  if (allow_multiple) options |= FOS_ALLOWMULTISELECT;
  dialog->SetOptions(options);

  const COMDLG_FILTERSPEC filters[] = {
      {L"Images", L"*.png;*.jpg;*.jpeg;*.bmp;*.gif;*.webp"},
  };
  dialog->SetFileTypes(1, filters);
  dialog->SetFileTypeIndex(1);

  HWND owner = GetForegroundWindow();
  if (owner == nullptr) owner = GetDesktopWindow();
  hr = dialog->Show(owner);
  if (hr == HRESULT_FROM_WIN32(ERROR_CANCELLED)) {
    dialog->Release();
    if (uninitialize) CoUninitialize();
    return ::flutter::EncodableList();
  }
  if (FAILED(hr)) {
    dialog->Release();
    if (uninitialize) CoUninitialize();
    return FlutterError("picker-error", "File dialog failed");
  }

  IShellItemArray* items = nullptr;
  hr = dialog->GetResults(&items);
  dialog->Release();
  if (FAILED(hr) || items == nullptr) {
    if (uninitialize) CoUninitialize();
    return FlutterError("picker-error", "Could not read selected files");
  }

  ::flutter::EncodableList picked;
  DWORD count = 0;
  items->GetCount(&count);
  for (DWORD index = 0; index < count; ++index) {
    IShellItem* item = nullptr;
    if (FAILED(items->GetItemAt(index, &item)) || item == nullptr) continue;
    PWSTR raw_path = nullptr;
    if (SUCCEEDED(item->GetDisplayName(SIGDN_FILESYSPATH, &raw_path)) &&
        raw_path != nullptr) {
      const std::wstring wide(raw_path);
      std::vector<uint8_t> bytes;
      if (ReadFileBytes(wide, bytes)) {
        const std::wstring filename =
            std::filesystem::path(wide).filename().wstring();
        picked.push_back(::flutter::EncodableValue(
            ::flutter::CustomEncodableValue(
                PickedImage(WideToUtf8(filename), std::move(bytes)))));
      }
      CoTaskMemFree(raw_path);
    }
    item->Release();
  }
  items->Release();
  if (uninitialize) CoUninitialize();
  return picked;
}

}  // namespace memories