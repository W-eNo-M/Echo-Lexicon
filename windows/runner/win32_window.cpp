#include "win32_window.h"
#include <dwmapi.h>
#include "resource.h"
namespace {
#ifndef DWMWA_USE_IMMERSIVE_DARK_MODE
#define DWMWA_USE_IMMERSIVE_DARK_MODE 20
#endif
constexpr const wchar_t kWindowClassName[] = L"FLUTTER_RUNNER_WIN32_WINDOW";
constexpr const wchar_t kGetPreferredBrightnessRegKey[] =
  L"Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize";
constexpr const wchar_t kGetPreferredBrightnessRegValue[] = L"AppsUseLightTheme";
constexpr UINT kMoveLeft = 0x1FF0;
constexpr UINT kMoveRight = 0x2000;
constexpr UINT kMoveCenter = 0x2010;
static int g_active_window_count = 0;
using EnableNonClientDpiScaling = BOOL __stdcall(HWND hwnd);
bool GetWorkArea(HMONITOR monitor, RECT& work_area) {
  MONITORINFO info{};
  info.cbSize = sizeof(info);
  if (!GetMonitorInfo(monitor, &info)) {
    return false;
  }
  work_area = info.rcWork;
  return true;
}
LONG HorizontalCenter(const RECT& rect) {
  return rect.left + (rect.right - rect.left) / 2;
}
void EnableFullDpiSupportIfAvailable(HWND hwnd) {
  HMODULE user32_module = LoadLibraryA("User32.dll");
  if (!user32_module) {
    return;
  }
  auto enable_non_client_dpi_scaling =
      reinterpret_cast<EnableNonClientDpiScaling*>(
          GetProcAddress(user32_module, "EnableNonClientDpiScaling"));
  if (enable_non_client_dpi_scaling != nullptr) {
    enable_non_client_dpi_scaling(hwnd);
  }
  FreeLibrary(user32_module);
}
}
class WindowClassRegistrar {
 public:
  ~WindowClassRegistrar() = default;
  static WindowClassRegistrar* GetInstance() {
    if (!instance_) {
      instance_ = new WindowClassRegistrar();
    }
    return instance_;
  }
  const wchar_t* GetWindowClass();
  void UnregisterWindowClass();
 private:
  WindowClassRegistrar() = default;
  static WindowClassRegistrar* instance_;
  bool class_registered_ = false;
};
WindowClassRegistrar* WindowClassRegistrar::instance_ = nullptr;
const wchar_t* WindowClassRegistrar::GetWindowClass() {
  if (!class_registered_) {
    WNDCLASS window_class{};
    window_class.hCursor = LoadCursor(nullptr, IDC_ARROW);
    window_class.lpszClassName = kWindowClassName;
    window_class.style = CS_HREDRAW | CS_VREDRAW;
    window_class.cbClsExtra = 0;
    window_class.cbWndExtra = 0;
    window_class.hInstance = GetModuleHandle(nullptr);
    window_class.hIcon =
        LoadIcon(window_class.hInstance, MAKEINTRESOURCE(IDI_APP_ICON));
    window_class.hbrBackground = 0;
    window_class.lpszMenuName = nullptr;
    window_class.lpfnWndProc = Win32Window::WndProc;
    RegisterClass(&window_class);
    class_registered_ = true;
  }
  return kWindowClassName;
}
void WindowClassRegistrar::UnregisterWindowClass() {
  UnregisterClass(kWindowClassName, nullptr);
  class_registered_ = false;
}
Win32Window::Win32Window() {
  ++g_active_window_count;
}
Win32Window::~Win32Window() {
  --g_active_window_count;
  Destroy();
}
bool Win32Window::Create(const std::wstring& title) {
  Destroy();
  const wchar_t* window_class =
      WindowClassRegistrar::GetInstance()->GetWindowClass();
  POINT cursor{};
  GetCursorPos(&cursor);
  HMONITOR monitor = MonitorFromPoint(cursor, MONITOR_DEFAULTTONEAREST);
  RECT work_area;
  if (!GetWorkArea(monitor, work_area)) {
    return false;
  }
  const DWORD window_style = WS_CAPTION | WS_SYSMENU | WS_MINIMIZEBOX;
  const RECT bounds = SnapBounds(work_area);
  HWND window = CreateWindow(
      window_class, title.c_str(), window_style, bounds.left, bounds.top,
      bounds.right - bounds.left, bounds.bottom - bounds.top,
      nullptr, nullptr, GetModuleHandle(nullptr), this);
  if (!window) {
    return false;
  }
  if (HMENU menu = GetSystemMenu(window, FALSE)) {
    InsertMenu(menu, SC_CLOSE, MF_BYCOMMAND | MF_STRING, kMoveLeft,
               L"Move left");
    InsertMenu(menu, SC_CLOSE, MF_BYCOMMAND | MF_STRING, kMoveCenter,
               L"Move to center");
    InsertMenu(menu, SC_CLOSE, MF_BYCOMMAND | MF_STRING, kMoveRight,
               L"Move right");
    InsertMenu(menu, SC_CLOSE, MF_BYCOMMAND | MF_SEPARATOR, 0, nullptr);
  }
  UpdateTheme(window);
  return OnCreate();
}
RECT Win32Window::SnapBounds(const RECT& work_area) const {
  const LONG work_width = work_area.right - work_area.left;
  const LONG width = work_width / 3;
  LONG left = work_area.left;
  switch (snap_position_) {
    case SnapPosition::kLeft:
      break;
    case SnapPosition::kCenter:
      left += (work_width - width) / 2;
      break;
    case SnapPosition::kRight:
      left = work_area.right - width;
      break;
  }
  return RECT{left, work_area.top, left + width, work_area.bottom};
}
void Win32Window::FitToWorkArea(HMONITOR monitor) {
  RECT work_area;
  if (GetWorkArea(monitor, work_area)) {
    const RECT bounds = SnapBounds(work_area);
    SetWindowPos(window_handle_, nullptr, bounds.left, bounds.top,
                 bounds.right - bounds.left, bounds.bottom - bounds.top,
                 SWP_NOZORDER | SWP_NOACTIVATE);
  }
}
bool Win32Window::Show() {
  return ShowWindow(window_handle_, SW_SHOWNORMAL);
}
LRESULT CALLBACK Win32Window::WndProc(HWND const window,
                                      UINT const message,
                                      WPARAM const wparam,
                                      LPARAM const lparam) noexcept {
  if (message == WM_NCCREATE) {
    auto window_struct = reinterpret_cast<CREATESTRUCT*>(lparam);
    SetWindowLongPtr(window, GWLP_USERDATA,
                     reinterpret_cast<LONG_PTR>(window_struct->lpCreateParams));
    auto that = static_cast<Win32Window*>(window_struct->lpCreateParams);
    EnableFullDpiSupportIfAvailable(window);
    that->window_handle_ = window;
  } else if (Win32Window* that = GetThisFromHandle(window)) {
    return that->MessageHandler(window, message, wparam, lparam);
  }
  return DefWindowProc(window, message, wparam, lparam);
}
LRESULT
Win32Window::MessageHandler(HWND hwnd,
                            UINT const message,
                            WPARAM const wparam,
                            LPARAM const lparam) noexcept {
  switch (message) {
    case WM_DESTROY:
      window_handle_ = nullptr;
      Destroy();
      if (quit_on_close_) {
        PostQuitMessage(0);
      }
      return 0;
    case WM_SYSCOMMAND:
      switch (wparam & 0xFFF0) {
        case kMoveLeft:
          snap_position_ = SnapPosition::kLeft;
          break;
        case kMoveCenter:
          snap_position_ = SnapPosition::kCenter;
          break;
        case kMoveRight:
          snap_position_ = SnapPosition::kRight;
          break;
        case SC_SIZE:
        case SC_MAXIMIZE:
          return 0;
        default:
          return DefWindowProc(hwnd, message, wparam, lparam);
      }
      FitToWorkArea(MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST));
      return 0;
    case WM_ENTERSIZEMOVE:
      moving_ = true;
      break;
    case WM_EXITSIZEMOVE: {
      moving_ = false;
      HMONITOR monitor = MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
      RECT bounds;
      RECT work_area;
      if (GetWindowRect(hwnd, &bounds) && GetWorkArea(monitor, work_area)) {
        const LONG center = HorizontalCenter(bounds);
        const LONG third = (work_area.right - work_area.left) / 3;
        if (center < work_area.left + third) {
          snap_position_ = SnapPosition::kLeft;
        } else if (center >= work_area.right - third) {
          snap_position_ = SnapPosition::kRight;
        } else {
          snap_position_ = SnapPosition::kCenter;
        }
      }
      FitToWorkArea(monitor);
      return 0;
    }
    case WM_DPICHANGED:
      if (!moving_ && !minimized_) {
        const auto* suggested = reinterpret_cast<const RECT*>(lparam);
        FitToWorkArea(MonitorFromRect(suggested, MONITOR_DEFAULTTONEAREST));
      }
      return 0;
    case WM_SETTINGCHANGE:
      if (wparam != SPI_SETWORKAREA) {
        break;
      }
      [[fallthrough]];
    case WM_DISPLAYCHANGE:
      if (!moving_ && !minimized_) {
        FitToWorkArea(MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST));
      }
      break;
    case WM_SIZE: {
      const bool restored = minimized_ && wparam == SIZE_RESTORED;
      minimized_ = wparam == SIZE_MINIMIZED;
      if (restored) {
        FitToWorkArea(MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST));
      }
      RECT rect = GetClientArea();
      if (child_content_ != nullptr) {
        MoveWindow(child_content_, rect.left, rect.top, rect.right - rect.left,
                   rect.bottom - rect.top, TRUE);
      }
      return 0;
    }
    case WM_ACTIVATE:
      if (child_content_ != nullptr) {
        SetFocus(child_content_);
      }
      return 0;
    case WM_DWMCOLORIZATIONCOLORCHANGED:
      UpdateTheme(hwnd);
      return 0;
  }
  return DefWindowProc(window_handle_, message, wparam, lparam);
}
void Win32Window::Destroy() {
  OnDestroy();
  if (window_handle_) {
    DestroyWindow(window_handle_);
    window_handle_ = nullptr;
  }
  if (g_active_window_count == 0) {
    WindowClassRegistrar::GetInstance()->UnregisterWindowClass();
  }
}
Win32Window* Win32Window::GetThisFromHandle(HWND const window) noexcept {
  return reinterpret_cast<Win32Window*>(
      GetWindowLongPtr(window, GWLP_USERDATA));
}
void Win32Window::SetChildContent(HWND content) {
  child_content_ = content;
  SetParent(content, window_handle_);
  RECT frame = GetClientArea();
  MoveWindow(content, frame.left, frame.top, frame.right - frame.left,
             frame.bottom - frame.top, true);
  SetFocus(child_content_);
}
RECT Win32Window::GetClientArea() {
  RECT frame;
  GetClientRect(window_handle_, &frame);
  return frame;
}
HWND Win32Window::GetHandle() {
  return window_handle_;
}
void Win32Window::SetQuitOnClose(bool quit_on_close) {
  quit_on_close_ = quit_on_close;
}
bool Win32Window::OnCreate() {
  return true;
}
void Win32Window::OnDestroy() {
}
void Win32Window::UpdateTheme(HWND const window) {
  DWORD light_mode;
  DWORD light_mode_size = sizeof(light_mode);
  LSTATUS result = RegGetValue(HKEY_CURRENT_USER, kGetPreferredBrightnessRegKey,
                               kGetPreferredBrightnessRegValue,
                               RRF_RT_REG_DWORD, nullptr, &light_mode,
                               &light_mode_size);
  if (result == ERROR_SUCCESS) {
    BOOL enable_dark_mode = light_mode == 0;
    DwmSetWindowAttribute(window, DWMWA_USE_IMMERSIVE_DARK_MODE,
                          &enable_dark_mode, sizeof(enable_dark_mode));
  }
}
