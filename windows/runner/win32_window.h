#ifndef RUNNER_WIN32_WINDOW_H_
#define RUNNER_WIN32_WINDOW_H_
#include <windows.h>
#include <string>
class Win32Window {
 public:
  Win32Window();
  virtual ~Win32Window();
  bool Create(const std::wstring& title);
  bool Show();
  void Destroy();
  void SetChildContent(HWND content);
  HWND GetHandle();
  void SetQuitOnClose(bool quit_on_close);
  RECT GetClientArea();
 protected:
  virtual LRESULT MessageHandler(HWND window,
                                 UINT const message,
                                 WPARAM const wparam,
                                 LPARAM const lparam) noexcept;
  virtual bool OnCreate();
  virtual void OnDestroy();
 private:
  enum class SnapPosition { kLeft, kCenter, kRight };
  friend class WindowClassRegistrar;
  static LRESULT CALLBACK WndProc(HWND const window,
                                  UINT const message,
                                  WPARAM const wparam,
                                  LPARAM const lparam) noexcept;
  static Win32Window* GetThisFromHandle(HWND const window) noexcept;
  static void UpdateTheme(HWND const window);
  RECT SnapBounds(const RECT& work_area) const;
  void FitToWorkArea(HMONITOR monitor);
  bool quit_on_close_ = false;
  SnapPosition snap_position_ = SnapPosition::kRight;
  bool moving_ = false;
  bool minimized_ = false;
  HWND window_handle_ = nullptr;
  HWND child_content_ = nullptr;
};
#endif
