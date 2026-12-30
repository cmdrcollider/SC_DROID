#include "flutter_window.h"

#include <algorithm>
#include <optional>
#include <shellapi.h>
#include <string>
#include <utility>
#include <variant>

#include "flutter/generated_plugin_registrant.h"
#include "resource.h"

namespace {
constexpr UINT kRelayTrayMessage = WM_APP + 1;
constexpr UINT kRelayTrayIconId = 1;
constexpr UINT kRelayOpen = 0x7101;
constexpr UINT kRelayMinimizeToTray = 0x7102;
constexpr UINT kRelayExit = 0x7103;
constexpr UINT kRelayClient = 0x7104;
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
        } else if (call.method_name() == "setIconState") {
          const auto* state = call.arguments()
                                  ? std::get_if<std::string>(call.arguments())
                                  : nullptr;
          int resource = 0;
          if (state && *state == "normal") resource = IDI_APP_ICON;
          if (state && *state == "error") resource = IDI_TRAY_ERROR;
          if (state && *state == "connected") resource = IDI_TRAY_CONNECTED;
          if (!resource) {
            result->Error("invalid_arguments", "Invalid relay tray icon state");
          } else if (!relay_tray_enabled_ || !UpdateRelayTrayIcon(resource)) {
            result->Error("tray_unavailable", "Could not update the tray icon");
          } else {
            relay_tray_icon_resource_ = resource;
            result->Success();
          }
        } else if (call.method_name() == "setClientAddresses") {
          if (!relay_tray_enabled_) {
            result->Error("tray_unavailable", "The relay tray is unavailable");
            return;
          }
          const auto* addresses = call.arguments()
                                      ? std::get_if<flutter::EncodableList>(
                                            call.arguments())
                                      : nullptr;
          if (!addresses) {
            result->Error("invalid_arguments", "Expected a list of client IP addresses");
            return;
          }
          std::vector<std::wstring> clients;
          for (const auto& value : *addresses) {
            const auto* address = std::get_if<std::string>(&value);
            if (!address || address->empty() ||
                !std::all_of(address->begin(), address->end(), [](char ch) {
                  return (ch >= '0' && ch <= '9') || ch == '.';
                })) {
              result->Error("invalid_arguments", "Expected IPv4 client addresses");
              return;
            }
            clients.emplace_back(address->begin(), address->end());
          }
          relay_tray_clients_ = std::move(clients);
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
      GetModuleHandle(nullptr), MAKEINTRESOURCE(relay_tray_icon_resource_),
      IMAGE_ICON, GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON),
      LR_SHARED));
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

bool FlutterWindow::UpdateRelayTrayIcon(int resource) {
  NOTIFYICONDATA icon{};
  icon.cbSize = sizeof(icon);
  icon.hWnd = relay_tray_window_;
  icon.uID = kRelayTrayIconId;
  icon.uFlags = NIF_ICON;
  icon.hIcon = static_cast<HICON>(LoadImage(
      GetModuleHandle(nullptr), MAKEINTRESOURCE(resource), IMAGE_ICON,
      GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), LR_SHARED));
  return icon.hIcon && Shell_NotifyIcon(NIM_MODIFY, &icon);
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
  bool success = AppendMenu(menu, MF_STRING, kRelayOpen, L"Open") &&
                 AppendMenu(menu, MF_STRING, kRelayMinimizeToTray,
                            L"Minimize to Tray");
  if (success && !relay_tray_clients_.empty()) {
    HMENU clients = CreatePopupMenu();
    if (!clients) {
      success = false;
    } else {
      for (const auto& address : relay_tray_clients_) {
        if (!AppendMenu(clients, MF_STRING, kRelayClient, address.c_str())) {
          success = false;
          break;
        }
      }
      if (success) {
        success = AppendMenu(menu, MF_POPUP | MF_STRING,
                             reinterpret_cast<UINT_PTR>(clients),
                             L"Active Connections");
      }
      if (!success) DestroyMenu(clients);
    }
  }
  success = success && AppendMenu(menu, MF_SEPARATOR, 0, nullptr) &&
            AppendMenu(menu, MF_STRING, kRelayExit, L"Exit");
  if (!success) {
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
    if (message == WM_COMMAND) {
      switch (LOWORD(wparam)) {
        case kRelayOpen:
        case kRelayClient:
          ShowRelayWindow();
          return 0;
        case kRelayMinimizeToTray:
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
