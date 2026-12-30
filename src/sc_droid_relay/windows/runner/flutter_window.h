#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <memory>
#include <string>
#include <vector>

#include "resource.h"
#include "win32_window.h"

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      relay_tray_channel_;
  bool relay_tray_enabled_ = false;
  bool relay_quitting_ = false;
  int relay_tray_icon_resource_ = IDI_APP_ICON;
  HWND relay_tray_window_ = nullptr;
  UINT taskbar_created_message_ = 0;
  std::vector<std::wstring> relay_tray_clients_;

  bool AddRelayTrayIcon();
  bool UpdateRelayTrayIcon(int resource);
  void ShowRelayWindow();
  void ShowRelayTrayMenu();
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
