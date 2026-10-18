import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Reminder taps (and reminders while the app is open) reach flutter_local_notifications only through the
    // notification centre delegate; FlutterAppDelegate forwards it to the plugins.
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Premium app icons (D26): "set" with a name from the asset catalog's alternate icons, or nil for the default.
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AppIcon") else { return }
    let channel = FlutterMethodChannel(name: "endless_mahjong/app_icon", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "current":
        result(UIApplication.shared.alternateIconName)
      case "set":
        guard UIApplication.shared.supportsAlternateIcons else { return result(false) }
        UIApplication.shared.setAlternateIconName(call.arguments as? String) { error in
          DispatchQueue.main.async { result(error == nil) } // Flutter replies must come back on the main thread
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
