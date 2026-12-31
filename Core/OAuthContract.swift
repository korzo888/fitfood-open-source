import Foundation

public struct OAuthResult: Equatable, Sendable {
  public var code: String
  public var client: String
}
public enum OAuthContract {
  public static let initialClient = "dynamic_agent_client"
  public static let model = "gpt-6.2-sol"
  public static let scopes =
    "openid profile email offline_access resource.invoke chatgpt.tokens.use.direct"
  public static let resource = "https://api.openai.com/v1"
  public static func responseInput(_ text: String, jpeg: Data? = nil) throws -> [[String: Any]] {
    guard let jpeg else { return [["role":"user","content":text]] }
    guard jpeg.count > 3, jpeg.count <= 1_500_000, Array(jpeg.prefix(3)) == [0xff,0xd8,0xff] else { throw FitError.invalid }
    let parts: [[String:Any]] = [
      ["type":"input_text","text":text],
      ["type":"input_image","image_url":"data:image/jpeg;base64,"+jpeg.base64EncodedString(),"detail":"auto"]
    ]
    return [["role":"user","content":parts]]
  }
  public static func callback(target: String, state: String, previousClient: String?)
    -> OAuthResult?
  {
    guard target.count <= 8192, target.hasPrefix("/auth/callback?"),
      let url = URLComponents(string: target), url.path == "/auth/callback", let q = url.queryItems
    else { return nil }
    var values: [String: String] = [:]
    for item in q {
      guard values[item.name] == nil, let v = item.value else { return nil }
      values[item.name] = v
    }
    guard values["state"] == state, values["error"] == nil, let code = values["code"],
      !code.isEmpty, code.count <= 4096
    else { return nil }
    guard let client = values["client_id"] ?? previousClient, client.hasPrefix("oaiapp_"),
      client.count <= 256,
      client.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_" || $0 == "-") }),
      previousClient == nil || previousClient == client
    else { return nil }
    return OAuthResult(code: code, client: client)
  }
  public static func sse(_ lines: [String]) throws -> String {
    var text = ""
    var complete = false
    for line in lines where line.hasPrefix("data:") {
      let s = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
      if s == "[DONE]" { continue }
      guard let d = s.data(using: .utf8),
        let o = try JSONSerialization.jsonObject(with: d) as? [String: Any],
        let type = o["type"] as? String
      else { throw FitError.invalid }
      switch type {
      case "response.output_text.delta": if let delta = o["delta"] as? String { text += delta }
      case "response.completed": complete = true
      case "response.failed", "response.incomplete", "error": throw FitError.invalid
      default: break
      }
      guard text.utf8.count <= 32_000 else { throw FitError.invalid }
    }
    guard complete, !text.isEmpty else { throw FitError.invalid }
    return text
  }
}
