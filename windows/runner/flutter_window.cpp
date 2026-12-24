#include "flutter_window.h"

#include <flutter/standard_method_codec.h>
#include <shellapi.h>

#include <optional>

#include "flutter/generated_plugin_registrant.h"

namespace {

// Leaves a thin line for a taskbar that hides itself. Without it a maximized
// window covers the whole screen: Windows and the graphics card take the app
// for a game, and the taskbar cannot come back.
void LeaveRoomForHiddenTaskbar(RECT* client) {
  constexpr LONG kLine = 2;
  MONITORINFO monitor = {sizeof(monitor)};
  if (!GetMonitorInfo(MonitorFromRect(client, MONITOR_DEFAULTTONEAREST),
                      &monitor)) {
    return;
  }
  const auto hides_at = [&](UINT edge) {
    APPBARDATA bar = {sizeof(bar)};
    bar.uEdge = edge;
    bar.rc = monitor.rcMonitor;
    return SHAppBarMessage(ABM_GETAUTOHIDEBAREX, &bar) != 0;
  };
  if (hides_at(ABE_BOTTOM)) {
    client->bottom -= kLine;
  } else if (hides_at(ABE_TOP)) {
    client->top += kLine;
  } else if (hides_at(ABE_LEFT)) {
    client->left += kLine;
  } else if (hides_at(ABE_RIGHT)) {
    client->right -= kLine;
  }
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {
  if (big_icon_) {
    DestroyIcon(big_icon_);
  }
  if (small_icon_) {
    DestroyIcon(small_icon_);
  }
}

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

  icon_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "namaa/app_icon",
          &flutter::StandardMethodCodec::GetInstance());
  icon_channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    if (call.method_name() != "set") {
      result->NotImplemented();
      return;
    }
    const auto* asset = std::get_if<std::string>(call.arguments());
    if (asset && SetWindowIcon(*asset)) {
      result->Success();
    } else {
      result->Error("icon_not_set", "The icon file could not be loaded");
    }
  });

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

bool FlutterWindow::SetWindowIcon(const std::string& asset) {
  const std::string folder = "assets/app_icons/";
  const std::string extension = ".ico";
  if (asset.size() <= folder.size() + extension.size() ||
      asset.compare(0, folder.size(), folder) != 0 ||
      asset.compare(asset.size() - extension.size(), extension.size(),
                    extension) != 0 ||
      asset.find("..") != std::string::npos) {
    return false;
  }

  wchar_t exe[MAX_PATH];
  const DWORD length = GetModuleFileNameW(nullptr, exe, MAX_PATH);
  if (length == 0 || length == MAX_PATH) {
    return false;
  }
  std::wstring path(exe, length);
  path.resize(path.find_last_of(L'\\') + 1);
  std::wstring file;
  for (const char c : asset) {
    file += c == '/' ? L'\\' : static_cast<wchar_t>(c);
  }
  path += L"data\\flutter_assets\\" + file;

  const HWND window = GetHandle();
  const UINT dpi = GetDpiForWindow(window);
  const auto load = [&](int width, int height) {
    return static_cast<HICON>(
        LoadImageW(nullptr, path.c_str(), IMAGE_ICON,
                   GetSystemMetricsForDpi(width, dpi),
                   GetSystemMetricsForDpi(height, dpi), LR_LOADFROMFILE));
  };
  const HICON big = load(SM_CXICON, SM_CYICON);
  const HICON small_icon = load(SM_CXSMICON, SM_CYSMICON);
  if (!big || !small_icon) {
    if (big) {
      DestroyIcon(big);
    }
    if (small_icon) {
      DestroyIcon(small_icon);
    }
    return false;
  }

  SendMessage(window, WM_SETICON, ICON_BIG, reinterpret_cast<LPARAM>(big));
  SendMessage(window, WM_SETICON, ICON_SMALL,
              reinterpret_cast<LPARAM>(small_icon));
  if (big_icon_) {
    DestroyIcon(big_icon_);
  }
  if (small_icon_) {
    DestroyIcon(small_icon_);
  }
  big_icon_ = big;
  small_icon_ = small_icon;
  return true;
}

void FlutterWindow::OnDestroy() {
  icon_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      if (message == WM_NCCALCSIZE && wparam && IsZoomed(hwnd)) {
        LeaveRoomForHiddenTaskbar(
            &reinterpret_cast<NCCALCSIZE_PARAMS*>(lparam)->rgrc[0]);
      }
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
