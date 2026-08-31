import Flutter
import UIKit
import AudioToolbox
import UserNotifications
import FirebaseCore
import FirebaseMessaging

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    IncomingCallManager.shared.start()
    if Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil {
      FirebaseApp.configure()
    }
    UNUserNotificationCenter.current().delegate = self
    application.registerForRemoteNotifications()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    if FirebaseApp.app() != nil {
      Messaging.messaging().apnsToken = deviceToken
    }
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "IncomingCallPlugin") {
      IncomingCallPlugin.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ChatAlertSound") {
      let channel = FlutterMethodChannel(
        name: "com.kooshin.dr_xaadle/chat_alert",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        if call.method == "play" {
          playDefaultChatNotificationSound(result: result)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }
}

/// AudioToolbox `kSystemSoundID_UserPreferredAlert` (0x1000). The C macro is
/// not imported into Swift on all SDKs.
private let userPreferredAlertSoundID: SystemSoundID = 0x00001000

/// Plays the user's default notification sound (`UNNotificationSound.default`).
/// In-app banners cannot post a visible `UNNotification` without duplicating UI,
/// so this uses the AudioToolbox id that maps to that same Settings tone.
private func playDefaultChatNotificationSound(result: @escaping FlutterResult) {
  UNUserNotificationCenter.current().getNotificationSettings { settings in
    DispatchQueue.main.async {
      if settings.authorizationStatus == .denied {
        result(nil)
        return
      }
      if (settings.authorizationStatus == .authorized ||
          settings.authorizationStatus == .provisional) &&
          settings.soundSetting == .disabled {
        result(nil)
        return
      }
      AudioServicesPlayAlertSoundWithCompletion(userPreferredAlertSoundID, nil)
      result(nil)
    }
  }
}
