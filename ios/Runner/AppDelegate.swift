import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "namaa/app_icon",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      let prefix = "AppIcon-"
      switch call.method {
      case "get":
        result(
          UIApplication.shared.alternateIconName.map { String($0.dropFirst(prefix.count)) }
            ?? "original")
      case "set":
        guard let icon = call.arguments as? String else {
          result(FlutterError(code: "unknown_icon", message: nil, details: nil))
          return
        }
        UIApplication.shared.setAlternateIconName(icon == "original" ? nil : prefix + icon) {
          error in
          DispatchQueue.main.async {
            result(
              error.map {
                FlutterError(
                  code: "icon_not_set", message: $0.localizedDescription, details: nil)
              })
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    // A shake plays a part on the Welcome screen, so it does not offer to undo there.
    let undo = FlutterMethodChannel(
      name: "namaa/shake_to_undo",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    undo.setMethodCallHandler { call, result in
      guard call.method == "set", let on = call.arguments as? Bool else {
        result(FlutterMethodNotImplemented)
        return
      }
      UIApplication.shared.applicationSupportsShakeToEdit = on
      result(nil)
    }
  }
}
