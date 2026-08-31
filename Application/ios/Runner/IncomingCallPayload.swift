import Foundation

struct IncomingCallPayload {
  let callId: String
  let callerId: String
  let callerName: String
  let callType: String
  let receiverId: String
  let appointmentId: String
  let timeoutMs: Int

  var isVideo: Bool { callType == "video" }
  var headline: String { isVideo ? "Incoming video call" : "Incoming audio call" }

  var asDictionary: [String: String] {
    [
      "callId": callId,
      "callerId": callerId,
      "callerName": callerName,
      "callType": callType,
      "receiverId": receiverId,
      "appointmentId": appointmentId,
      "timeoutMs": String(timeoutMs),
    ]
  }

  static func parse(_ raw: [AnyHashable: Any]) -> IncomingCallPayload? {
    let source: [AnyHashable: Any]
    if let nested = raw["data"] as? [AnyHashable: Any] {
      source = nested
    } else {
      source = raw
    }
    func string(_ key: String) -> String {
      if let value = source[key] as? String {
        return value
      }
      if let value = source[key] as? NSNumber {
        return value.stringValue
      }
      return ""
    }
    let callId = string("callId")
    let callerId = string("callerId")
    let receiverId = string("receiverId")
    if callId.isEmpty || callerId.isEmpty || receiverId.isEmpty {
      return nil
    }
    let timeout = Int(string("timeoutMs")) ?? 30_000
    return IncomingCallPayload(
      callId: callId,
      callerId: callerId,
      callerName: string("callerName").isEmpty ? "Dr Xaadle" : string("callerName"),
      callType: string("callType") == "video" ? "video" : "audio",
      receiverId: receiverId,
      appointmentId: string("appointmentId"),
      timeoutMs: timeout
    )
  }
}
