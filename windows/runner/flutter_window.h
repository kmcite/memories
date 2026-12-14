#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>

#include <memory>

#include "biometric_lock_service.h"
#include "database_service.h"
#include "image_picker.h"
#include "preferences_service.h"
#include "win32_window.h"

class FlutterWindow : public Win32Window {
 public:
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  flutter::DartProject project_;
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;
  std::unique_ptr<memories::ImagePickerHost> image_picker_;
  std::unique_ptr<memories::DatabaseHost> database_;
  std::unique_ptr<memories::PreferencesHost> preferences_;
  std::unique_ptr<memories::BiometricLockHost> biometric_lock_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_