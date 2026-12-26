#include "flutter_window.h"

#include <optional>
#include <shellapi.h>

#include "flutter/generated_plugin_registrant.h"
#include "resource.h"

namespace {
constexpr UINT kRelayTrayMessage = WM_APP + 1;
constexpr UINT kRelayTrayIconId = 1;
constexpr UINT kRelayOpen = 0x7101;
constexpr UINT kRelayMinimize = 0x7102;
constexpr UINT kRelayExit = 0x7103;
}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  relay_tray_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "sc_droid/relay_tray",
          &flutter::StandardMethodCodec::GetInstance());
  relay_tray_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "initialize") {
          if (taskbar_created_message_ == 0) {
            result->Error("tray_unavailable",
                          "Could not register the taskbar recovery message");
            return;
          }
          if (!relay_tray_enabled_ && !AddRelayTrayIcon()) {
            result->Error("tray_unavailable", "Could not create the tray icon");
            return;
          }
          relay_tray_enabled_ = true;
          if (IsIconic(GetHandle())) {
            ShowWindow(GetHandle(), SW_HIDE);
          }
          result->Success();
        } else if (call.method_name() == "show") {
          ShowRelayWindow();
          result->Success();
        } else if (call.method_name() == "minimize") {
          if (!relay_tray_enabled_) {
            result->Error("tray_unavailable", "The relay tray is unavailable");
            return;
          }
          ShowWindow(GetHandle(), SW_HIDE);
          result->Success();
        } else if (call.method_name() == "quit") {
          relay_quitting_ = true;
          if (!PostMessage(GetHandle(), WM_CLOSE, 0, 0)) {
            relay_quitting_ = false;
            result->Error("exit_failed", "Could not close the relay window");
            return;
          }
          result->Success();
        } else {
          result->NotImplemented();
        }
      });
  taskbar_created_message_ = RegisterWindowMessage(L"TaskbarCreated");
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (relay_tray_enabled_) {
    NOTIFYICONDATA icon{};
    icon.cbSize = sizeof(icon);
    icon.hWnd = relay_tray_window_;
    icon.uID = kRelayTrayIconId;
    if (!Shell_NotifyIcon(NIM_DELETE, &icon)) {
      OutputDebugStringW(L"Failed to remove relay tray icon.\n");
    }
    relay_tray_enabled_ = false;
    relay_tray_window_ = nullptr;
  }
  relay_tray_channel_.reset();
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

bool FlutterWindow::AddRelayTrayIcon() {
  NOTIFYICONDATA icon{};
  icon.cbSize = sizeof(icon);
  icon.hWnd = GetHandle();
  icon.uID = kRelayTrayIconId;
  icon.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP;
  icon.uCallbackMessage = kRelayTrayMessage;
  icon.hIcon = static_cast<HICON>(LoadImage(
      GetModuleHandle(nullptr), MAKEINTRESOURCE(IDI_APP_ICON), IMAGE_ICON,
      GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), LR_SHARED));
  if (!icon.hIcon) {
    return false;
  }
  wcscpy_s(icon.szTip, L"SC_DROID Relay");
  if (!Shell_NotifyIcon(NIM_ADD, &icon)) {
    return false;
  }
  relay_tray_window_ = icon.hWnd;
  return true;
}

void FlutterWindow::ShowRelayWindow() {
  ShowWindow(GetHandle(), SW_RESTORE);
  SetForegroundWindow(GetHandle());
}

void FlutterWindow::ShowRelayTrayMenu() {
  HMENU menu = CreatePopupMenu();
  if (!menu) {
    MessageBox(GetHandle(), L"Could not open the relay tray menu.",
               L"SC_DROID Relay", MB_OK | MB_ICONERROR);
    return;
  }
  if (!AppendMenu(menu, MF_STRING, kRelayOpen, L"Open") ||
      !AppendMenu(menu, MF_STRING, kRelayMinimize, L"Minimize") ||
      !AppendMenu(menu, MF_SEPARATOR, 0, nullptr) ||
      !AppendMenu(menu, MF_STRING, kRelayExit, L"Exit")) {
    DestroyMenu(menu);
    MessageBox(GetHandle(), L"Could not create the relay tray menu.",
               L"SC_DROID Relay", MB_OK | MB_ICONERROR);
    return;
  }
  POINT cursor{};
  GetCursorPos(&cursor);
  SetForegroundWindow(GetHandle());
  TrackPopupMenu(menu, TPM_RIGHTBUTTON, cursor.x, cursor.y, 0, GetHandle(),
                 nullptr);
  DestroyMenu(menu);
  PostMessage(GetHandle(), WM_NULL, 0, 0);
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (relay_tray_enabled_) {
    if (taskbar_created_message_ != 0 && message == taskbar_created_message_) {
      if (!AddRelayTrayIcon()) {
        relay_tray_enabled_ = false;
        ShowRelayWindow();
        relay_tray_channel_->InvokeMethod(
            "trayError", std::make_unique<flutter::EncodableValue>(
                             "Could not restore the relay tray icon"));
      }
      return 0;
    }
    if (message == WM_CLOSE && !relay_quitting_) {
      relay_tray_channel_->InvokeMethod("exitRequested", nullptr);
      return 0;
    }
    if (message == WM_SYSCOMMAND && (wparam & 0xFFF0) == SC_MINIMIZE) {
      ShowWindow(hwnd, SW_HIDE);
      return 0;
    }
    if (message == WM_SIZE && wparam == SIZE_MINIMIZED) {
      ShowWindow(hwnd, SW_HIDE);
    }
    if (message == WM_COMMAND) {
      switch (LOWORD(wparam)) {
        case kRelayOpen:
          ShowRelayWindow();
          return 0;
        case kRelayMinimize:
          ShowWindow(hwnd, SW_HIDE);
          return 0;
        case kRelayExit:
          relay_tray_channel_->InvokeMethod("exitRequested", nullptr);
          return 0;
      }
    }
    if (message == kRelayTrayMessage && wparam == kRelayTrayIconId) {
      if (lparam == WM_LBUTTONDBLCLK) {
        ShowRelayWindow();
      } else if (lparam == WM_RBUTTONUP || lparam == WM_CONTEXTMENU) {
        ShowRelayTrayMenu();
      }
      return 0;
    }
  }
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
