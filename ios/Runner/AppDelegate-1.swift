import Flutter
import UIKit
import UserNotifications

// UIScene lifecycle (needed when building with Xcode 27 / the iOS 27 SDK,
// or the app won't open). Plugins are registered in
// didInitializeImplicitFlutterEngine instead of didFinishLaunching.
//
// Firebase is started from Dart (main.dart with firebase_options.dart), so
// there is no FirebaseApp.configure() here. That call needs
// GoogleService-Info.plist inside the app, and the file isn't added to the
// Xcode project, so it would crash the app at launch.
//
// No flutter_local_notifications import: with Swift Package Manager (the
// default since Flutter 3.44) this file can't import plugin modules
// ("Unable to resolve module dependency"). Its setPluginRegistrantCallback
// was only for notification action buttons handled in the background, and
// the app has none.
@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Lets notifications show while the app is open
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
