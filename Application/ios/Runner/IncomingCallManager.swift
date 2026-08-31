import AVFoundation
import CallKit
import PushKit
import UIKit

final class IncomingCallManager: NSObject, PKPushRegistryDelegate, CXProviderDelegate {
  static let shared = IncomingCallManager()

  private var provider: CXProvider!
  private let controller = CXCallController()
  private var registry: PKPushRegistry?
  private var calls: [UUID: IncomingCallPayload] = [:]
  private var callIds: [String: UUID] = [:]
  private var timeoutWork: [UUID: DispatchWorkItem] = [:]
  private var answered: Set<UUID> = []
  private(set) var currentUUID: UUID?

  func start() {
    let config = CXProviderConfiguration(localizedName: "Dr Xaadle")
    config.supportsVideo = true
    config.maximumCallsPerCallGroup = 1
    config.maximumCallGroups = 1
    config.supportedHandleTypes = [.generic]
    config.includesCallsInRecents = false
    // ringtoneSound left nil so CallKit uses the user's default iPhone ringtone.
    if let icon = UIImage(named: "CallKitIcon") {
      config.iconTemplateImageData = icon.pngData()
    }
    provider = CXProvider(configuration: config)
    provider.setDelegate(self, queue: DispatchQueue.main)

    let push = PKPushRegistry(queue: DispatchQueue.main)
    push.delegate = self
    push.desiredPushTypes = [.voIP]
    registry = push
  }

  func pushRegistry(_ registry: PKPushRegistry, didUpdate pushCredentials: PKPushCredentials, for type: PKPushType) {
    guard type == .voIP else { return }
    let token = pushCredentials.token.map { String(format: "%02x", $0) }.joined()
    IncomingCallSession.shared.voipToken = token
    IncomingCallPlugin.shared?.emit(["event": "voipToken", "token": token])
  }

  func pushRegistry(_ registry: PKPushRegistry, didInvalidatePushTokenFor type: PKPushType) {
    guard type == .voIP else { return }
    IncomingCallSession.shared.voipToken = ""
    IncomingCallPlugin.shared?.emit(["event": "voipToken", "token": ""])
  }

  func pushRegistry(
    _ registry: PKPushRegistry,
    didReceiveIncomingPushWith payload: PKPushPayload,
    for type: PKPushType,
    completion: @escaping () -> Void
  ) {
    guard type == .voIP else {
      completion()
      return
    }
    let parsed = IncomingCallPayload.parse(payload.dictionaryPayload)
    reportIncoming(parsed, completion: completion)
  }

  func reportIncoming(_ payload: IncomingCallPayload?, completion: @escaping () -> Void) {
    if let payload, let existing = callIds[payload.callId] {
      currentUUID = existing
      IncomingCallPlugin.shared?.emitIncoming(payload)
      completion()
      return
    }

    let uuid = UUID()
    let update = CXCallUpdate()
    update.remoteHandle = CXHandle(type: .generic, value: payload?.callerName ?? "Dr Xaadle")
    update.localizedCallerName = payload?.callerName ?? "Dr Xaadle"
    update.hasVideo = payload?.isVideo ?? false
    update.supportsDTMF = false
    update.supportsHolding = false
    update.supportsGrouping = false
    update.supportsUngrouping = false

    if let payload {
      calls[uuid] = payload
      callIds[payload.callId] = uuid
    }

    provider.reportNewIncomingCall(with: uuid, update: update) { [weak self] error in
      if error != nil {
        completion()
        return
      }
      self?.currentUUID = uuid
      IncomingCallPlugin.shared?.emitIncoming(payload)
      if IncomingCallSession.shared.inCall && payload != nil {
        IncomingCallApi.respond(callId: payload!.callId, action: "busy")
        self?.end(uuid: uuid, reason: .failed)
      } else if let payload {
        self?.scheduleTimeout(uuid: uuid, payload: payload)
      } else {
        self?.end(uuid: uuid, reason: .failed)
      }
      completion()
    }
  }

  func answerFromCallKit(_ uuid: UUID) {
    guard let payload = calls[uuid] else { return }
    cancelTimeout(uuid)
    answered.insert(uuid)
    IncomingCallSession.shared.savePendingAccept(payload)
    IncomingCallPlugin.shared?.emitAccepted(payload)
  }

  func endFromCallKit(_ uuid: UUID) {
    cancelTimeout(uuid)
    let declined = !answered.contains(uuid)
    guard let payload = calls[uuid] else {
      cleanup(uuid)
      return
    }
    if declined {
      IncomingCallApi.respond(callId: payload.callId, action: "declined")
      IncomingCallPlugin.shared?.emitRejected(payload)
    } else {
      IncomingCallPlugin.shared?.emitEnded(payload)
    }
    cleanup(uuid)
  }

  func dismiss(callId: String?) {
    if let callId, let uuid = callIds[callId] {
      end(uuid: uuid, reason: .remoteEnded)
      return
    }
    if let uuid = currentUUID {
      end(uuid: uuid, reason: .remoteEnded)
    }
  }

  func requestAnswer() {
    guard let uuid = currentUUID, calls[uuid] != nil else { return }
    let action = CXAnswerCallAction(call: uuid)
    controller.request(CXTransaction(action: action)) { error in
      if let error {
        NSLog("CallKit answer request failed: \(error.localizedDescription)")
      }
    }
  }

  func endCurrentIfNeeded() {
    if let uuid = currentUUID {
      end(uuid: uuid, reason: .remoteEnded)
    }
  }

  private func scheduleTimeout(uuid: UUID, payload: IncomingCallPayload) {
    cancelTimeout(uuid)
    let work = DispatchWorkItem { [weak self] in
      self?.end(uuid: uuid, reason: .unanswered)
      IncomingCallPlugin.shared?.emit(["event": "callEnded"] + payload.asDictionary)
    }
    timeoutWork[uuid] = work
    DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(payload.timeoutMs), execute: work)
  }

  private func cancelTimeout(_ uuid: UUID) {
    timeoutWork[uuid]?.cancel()
    timeoutWork[uuid] = nil
  }

  private func end(uuid: UUID, reason: CXCallEndedReason) {
    cancelTimeout(uuid)
    provider.reportCall(with: uuid, endedAt: Date(), reason: reason)
    cleanup(uuid)
  }

  private func cleanup(_ uuid: UUID) {
    if let payload = calls.removeValue(forKey: uuid) {
      callIds.removeValue(forKey: payload.callId)
    }
    if currentUUID == uuid {
      currentUUID = nil
    }
    answered.remove(uuid)
  }

  func providerDidReset(_ provider: CXProvider) {
    timeoutWork.values.forEach { $0.cancel() }
    timeoutWork.removeAll()
    answered.removeAll()
    calls.removeAll()
    callIds.removeAll()
    currentUUID = nil
  }

  func provider(_ provider: CXProvider, perform action: CXStartCallAction) {
    action.fail()
  }

  func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) {
    let video = calls[action.callUUID]?.isVideo ?? false
    configureAudioSession(video: video)
    answerFromCallKit(action.callUUID)
    action.fulfill()
  }

  func provider(_ provider: CXProvider, perform action: CXEndCallAction) {
    endFromCallKit(action.callUUID)
    action.fulfill()
  }

  func provider(_ provider: CXProvider, didActivate audioSession: AVAudioSession) {
    IncomingCallPlugin.shared?.emit(["event": "audioActivated"])
  }

  func provider(_ provider: CXProvider, didDeactivate audioSession: AVAudioSession) {
    IncomingCallPlugin.shared?.emit(["event": "audioDeactivated"])
  }

  private func configureAudioSession(video: Bool) {
    let session = AVAudioSession.sharedInstance()
    do {
      try session.setCategory(
        .playAndRecord,
        mode: video ? .videoChat : .voiceChat,
        options: [.allowBluetooth, .allowBluetoothA2DP, .defaultToSpeaker]
      )
      try session.setActive(true)
    } catch {
      NSLog("CallKit audio session failed: \(error.localizedDescription)")
    }
  }
}

private func + (lhs: [String: String], rhs: [String: String]) -> [String: String] {
  var merged = lhs
  rhs.forEach { merged[$0] = $1 }
  return merged
}
