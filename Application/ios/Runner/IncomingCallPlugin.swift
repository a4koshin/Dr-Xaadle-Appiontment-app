import Flutter
import Foundation

final class IncomingCallPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  static var shared: IncomingCallPlugin?

  private var channel: FlutterMethodChannel?
  private var events: FlutterEventSink?

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = IncomingCallPlugin()
    shared = instance
    let channel = FlutterMethodChannel(
      name: "com.kooshin.dr_xaadle/incoming_call",
      binaryMessenger: registrar.messenger()
    )
    instance.channel = channel
    channel.setMethodCallHandler(instance.handle)
    let eventChannel = FlutterEventChannel(
      name: "com.kooshin.dr_xaadle/incoming_call_events",
      binaryMessenger: registrar.messenger()
    )
    eventChannel.setStreamHandler(instance)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "syncSession":
      IncomingCallSession.shared.sync(
        apiBaseUrl: args["apiBaseUrl"] as? String ?? "",
        accessToken: args["accessToken"] as? String ?? "",
        refreshToken: args["refreshToken"] as? String ?? "",
        userId: args["userId"] as? String ?? ""
      )
      result(nil)
    case "clearSession":
      IncomingCallSession.shared.clear()
      IncomingCallManager.shared.endCurrentIfNeeded()
      result(nil)
    case "setForeground":
      result(nil)
    case "setInCall":
      IncomingCallSession.shared.inCall = args["value"] as? Bool ?? false
      result(nil)
    case "answer":
      IncomingCallManager.shared.requestAnswer()
      result(nil)
    case "dismiss":
      IncomingCallManager.shared.dismiss(callId: args["callId"] as? String)
      result(nil)
    case "reportIncoming":
      if let payload = IncomingCallPayload.parse(args) {
        IncomingCallManager.shared.reportIncoming(payload) {
          result(nil)
        }
      } else {
        result(nil)
      }
    case "startDefaultRingtone":
      result(nil)
    case "stopDefaultRingtone":
      result(nil)
    case "handoffToOverlay":
      result(nil)
    case "consumePendingAccept":
      result(IncomingCallSession.shared.consumePendingAccept()?.asDictionary)
    case "canUseFullScreenIntent":
      result(true)
    case "openFullScreenSettings":
      result(nil)
    case "getVoipToken":
      result(IncomingCallSession.shared.voipToken)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    self.events = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    events = nil
    return nil
  }

  func emit(_ payload: [String: String]) {
    DispatchQueue.main.async {
      self.events?(payload)
    }
  }

  func emitIncoming(_ payload: IncomingCallPayload?) {
    guard let payload else { return }
    emit(["event": "incomingCall"] + payload.asDictionary)
  }

  func emitAccepted(_ payload: IncomingCallPayload) {
    emit(["event": "callAccepted"] + payload.asDictionary)
  }

  func emitRejected(_ payload: IncomingCallPayload) {
    emit(["event": "callRejected"] + payload.asDictionary)
  }

  func emitEnded(_ payload: IncomingCallPayload) {
    emit(["event": "callEnded"] + payload.asDictionary)
  }
}

private func + (lhs: [String: String], rhs: [String: String]) -> [String: String] {
  var merged = lhs
  rhs.forEach { merged[$0] = $1 }
  return merged
}
