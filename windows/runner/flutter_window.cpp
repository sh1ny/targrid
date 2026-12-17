#include "flutter_window.h"

#include <flutter/standard_method_codec.h>
#include <shellapi.h>
#include <unknwn.h>
#include <shobjidl.h>
#include <winrt/base.h>

#include <cstdint>
#include <optional>
#include <string>
#include <utility>
#include <variant>

#include "flutter/generated_plugin_registrant.h"

namespace {

std::optional<int64_t> VersionComponent(const flutter::EncodableValue& value) {
  if (const auto* n = std::get_if<int32_t>(&value); n && *n >= 0) {
    return *n;
  }
  if (const auto* n = std::get_if<int64_t>(&value); n && *n >= 0) {
    return *n;
  }
  return std::nullopt;
}

auto RegisterReleasePageChannel(flutter::BinaryMessenger* messenger,
                                HWND window) {
  auto channel = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "blackgrid/release_page",
      &flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler(
      [window](const auto& call, auto result) {
        std::wstring url = L"https://github.com/sh1ny/targrid/releases";
        if (call.method_name() == "openReleasePage") {
          const auto* components =
              std::get_if<flutter::EncodableList>(call.arguments());
          if (!components || components->size() != 3) {
            result->Error("invalid_version");
            return;
          }
          url += L"/tag/v";
          for (size_t i = 0; i < components->size(); ++i) {
            const auto component = VersionComponent((*components)[i]);
            if (!component) {
              result->Error("invalid_version");
              return;
            }
            if (i != 0) url += L'.';
            url += std::to_wstring(*component);
          }
        } else if (call.method_name() == "openReleaseIndex") {
          if (call.arguments() &&
              !std::holds_alternative<std::monostate>(*call.arguments())) {
            result->Error("invalid_arguments");
            return;
          }
        } else {
          result->NotImplemented();
          return;
        }
        const auto handle = ShellExecuteW(window, L"open", url.c_str(),
                                          nullptr, nullptr, SW_SHOWNORMAL);
        if (reinterpret_cast<INT_PTR>(handle) <= 32) {
          result->Error("launch_failed");
          return;
        }
        result->Success();
      });
  return channel;
}

auto RegisterGameFolderChannel(flutter::BinaryMessenger* messenger,
                               HWND window) {
  auto channel = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "blackgrid/game_folders",
      &flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler(
      [window, busy = std::make_shared<bool>(false)](const auto& call,
                                                     auto result) {
        if (call.method_name() != "pickFolder") {
          result->NotImplemented();
          return;
        }
        if (call.arguments() &&
            !std::holds_alternative<std::monostate>(*call.arguments())) {
          result->Error("invalid_arguments");
          return;
        }
        if (std::exchange(*busy, true)) {
          result->Error("dialog_busy");
          return;
        }
        const auto open = busy;
        std::optional<std::string> path;
        bool failed = false;
        try {
          winrt::com_ptr<IFileOpenDialog> dialog;
          winrt::check_hresult(::CoCreateInstance(
              CLSID_FileOpenDialog, nullptr, CLSCTX_INPROC_SERVER,
              IID_PPV_ARGS(dialog.put())));
          DWORD options = 0;
          winrt::check_hresult(dialog->GetOptions(&options));
          winrt::check_hresult(dialog->SetOptions(
              options | FOS_PICKFOLDERS | FOS_FORCEFILESYSTEM |
              FOS_PATHMUSTEXIST | FOS_NOCHANGEDIR));
          const HRESULT shown = dialog->Show(window);
          if (shown != HRESULT_FROM_WIN32(ERROR_CANCELLED)) {
            winrt::check_hresult(shown);
            winrt::com_ptr<IShellItem> item;
            winrt::check_hresult(dialog->GetResult(item.put()));
            PWSTR name = nullptr;
            winrt::check_hresult(item->GetDisplayName(SIGDN_FILESYSPATH, &name));
            std::unique_ptr<wchar_t, decltype(&::CoTaskMemFree)> owned(
                name, ::CoTaskMemFree);
            path = winrt::to_string(winrt::hstring(owned.get()));
          }
        } catch (const winrt::hresult_error&) {
          failed = true;
        }
        *open = false;
        if (failed) {
          result->Error("dialog_failed");
        } else if (path) {
          result->Success(flutter::EncodableValue(*path));
        } else {
          result->Success();
        }
      });
  return channel;
}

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
  local_data_channel_ =
      RegisterLocalDataChannel(flutter_controller_->engine()->messenger());
  audio_channel_ = RegisterAudioChannel(
      flutter_controller_->engine()->messenger(), GetHandle());
  recycle_channel_ = RegisterRecycleChannel(
      flutter_controller_->engine()->messenger(), GetHandle());
  release_page_channel_ = RegisterReleasePageChannel(
      flutter_controller_->engine()->messenger(), GetHandle());
  game_folder_channel_ = RegisterGameFolderChannel(
      flutter_controller_->engine()->messenger(), GetHandle());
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
  release_page_channel_.reset();
  game_folder_channel_.reset();
  recycle_channel_.reset();
  audio_channel_.reset();
  local_data_channel_.reset();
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
      return *result;
    }
  }

  switch (message) {
    case kRecycleChannelMessage:
      if (recycle_channel_) {
        recycle_channel_->HandleMessage(wparam);
      }
      return 0;
    case kAudioChannelMessage:
      if (audio_channel_) {
        audio_channel_->HandleMessage(wparam, lparam);
      }
      return 0;
    case WM_TIMER:
      if (wparam == kAudioChannelTimerId) {
        if (audio_channel_) {
          audio_channel_->HandleTimer();
        }
        return 0;
      }
      break;
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
