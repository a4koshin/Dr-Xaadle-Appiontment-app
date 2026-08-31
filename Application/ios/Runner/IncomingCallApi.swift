import Foundation

enum IncomingCallApi {
  static func respond(callId: String, action: String) {
    DispatchQueue.global(qos: .userInitiated).async {
      do {
        try postRespond(callId: callId, action: action)
      } catch {
        NSLog("IncomingCallApi respond failed: \(error.localizedDescription)")
      }
    }
  }

  private static func postRespond(callId: String, action: String) throws {
    let prefs = IncomingCallSession.shared
    let base = prefs.apiBaseUrl.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    guard !base.isEmpty, !callId.isEmpty else { return }

    var token = prefs.accessToken
    var status = try request(
      url: "\(base)/calls/\(callId)/respond",
      token: token,
      body: ["action": action]
    )
    if status == 401 {
      try refresh(base: base)
      token = IncomingCallSession.shared.accessToken
      status = try request(
        url: "\(base)/calls/\(callId)/respond",
        token: token,
        body: ["action": action]
      )
    }
    if status < 200 || status >= 300 {
      NSLog("IncomingCallApi HTTP \(status) for \(action)")
    }
  }

  private static func refresh(base: String) throws {
    let refreshToken = IncomingCallSession.shared.refreshToken
    guard !refreshToken.isEmpty else { return }
    let url = URL(string: "\(base)/auth/refresh")!
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try JSONSerialization.data(withJSONObject: ["refreshToken": refreshToken])
    let semaphore = DispatchSemaphore(value: 0)
    var data: Data?
    var response: URLResponse?
    var error: Error?
    URLSession.shared.dataTask(with: request) { d, r, e in
      data = d
      response = r
      error = e
      semaphore.signal()
    }.resume()
    semaphore.wait()
    if let error { throw error }
    let http = response as? HTTPURLResponse
    guard http?.statusCode == 200, let data else { return }
    let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
    let payload = json?["data"] as? [String: Any]
    guard let access = payload?["accessToken"] as? String,
          let refresh = payload?["refreshToken"] as? String else { return }
    IncomingCallSession.shared.saveTokens(accessToken: access, refreshToken: refresh)
  }

  private static func request(url: String, token: String, body: [String: String]) throws -> Int {
    guard let parsed = URL(string: url) else { return 0 }
    var request = URLRequest(url: parsed)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    if !token.isEmpty {
      request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    }
    request.httpBody = try JSONSerialization.data(withJSONObject: body)
    let semaphore = DispatchSemaphore(value: 0)
    var status = 0
    var error: Error?
    URLSession.shared.dataTask(with: request) { _, response, e in
      status = (response as? HTTPURLResponse)?.statusCode ?? 0
      error = e
      semaphore.signal()
    }.resume()
    semaphore.wait()
    if let error { throw error }
    return status
  }
}

final class IncomingCallSession {
  static let shared = IncomingCallSession()
  private let defaults = UserDefaults.standard
  private let prefix = "incoming_call."

  var apiBaseUrl: String {
    defaults.string(forKey: prefix + "apiBaseUrl") ?? ""
  }

  var accessToken: String {
    defaults.string(forKey: prefix + "accessToken") ?? ""
  }

  var refreshToken: String {
    defaults.string(forKey: prefix + "refreshToken") ?? ""
  }

  func sync(apiBaseUrl: String, accessToken: String, refreshToken: String, userId: String) {
    defaults.set(apiBaseUrl, forKey: prefix + "apiBaseUrl")
    defaults.set(accessToken, forKey: prefix + "accessToken")
    defaults.set(refreshToken, forKey: prefix + "refreshToken")
    defaults.set(userId, forKey: prefix + "userId")
  }

  func saveTokens(accessToken: String, refreshToken: String) {
    defaults.set(accessToken, forKey: prefix + "accessToken")
    defaults.set(refreshToken, forKey: prefix + "refreshToken")
  }

  func clear() {
    ["apiBaseUrl", "accessToken", "refreshToken", "userId", "pendingAccept"].forEach {
      defaults.removeObject(forKey: prefix + $0)
    }
    inCall = false
  }

  var inCall: Bool {
    get { defaults.bool(forKey: prefix + "inCall") }
    set { defaults.set(newValue, forKey: prefix + "inCall") }
  }

  var voipToken: String {
    get { defaults.string(forKey: prefix + "voipToken") ?? "" }
    set { defaults.set(newValue, forKey: prefix + "voipToken") }
  }

  func savePendingAccept(_ payload: IncomingCallPayload) {
    defaults.set(payload.asDictionary, forKey: prefix + "pendingAccept")
  }

  func consumePendingAccept() -> IncomingCallPayload? {
    guard let raw = defaults.dictionary(forKey: prefix + "pendingAccept") else {
      return nil
    }
    defaults.removeObject(forKey: prefix + "pendingAccept")
    return IncomingCallPayload.parse(raw)
  }
}
