import Foundation

public enum APIError: Error, Equatable {
  case http(Int)
  case invalidURL
}

/// Client de l'API d'ausoleil.app. Aucun calcul ici : le serveur fait tout.
public struct APIClient: Sendable {
  public static let productionBaseURL = URL(string: "https://ausoleil.app/api")!
  public static let siteURL = URL(string: "https://ausoleil.app")!

  public let baseURL: URL
  public let session: URLSession
  /// Langue demandée au serveur pour le résumé météo (`Accept-Language`).
  public let language: String

  public init(baseURL: URL = APIClient.productionBaseURL, session: URLSession = .shared,
              language: String = L10n.languageCode) {
    self.baseURL = baseURL
    self.session = session
    self.language = language
  }

  public func search(_ query: String, limit: Int = 10) async throws -> [Terrasse] {
    try await get("terrasses/search", ["q": query, "limit": String(limit)])
  }

  /// `date` au format `yyyy-MM-dd` ; nil pour aujourd'hui.
  public func timeline(terrasseID: Int, date: String? = nil) async throws -> TimelineResponse {
    try await get("terrasses/\(terrasseID)/timeline", date.map { ["date": $0] } ?? [:])
  }

  /// `datetime` au format `yyyy-MM-dd'T'HH:mm:ss`, heure de Paris ; nil pour maintenant.
  public func nearby(lat: Double, lon: Double, datetime: String? = nil, radius: Int? = nil) async throws -> NearbyResponse {
    var params = ["lat": String(lat), "lon": String(lon)]
    if let datetime { params["datetime"] = datetime }
    if let radius { params["radius"] = String(radius) }
    return try await get("terrasses/nearby", params)
  }

  public func geocode(_ query: String, limit: Int = 5) async throws -> [GeocodeResult] {
    try await get("geocode", ["q": query, "limit": String(limit)])
  }

  /// Affiche PNG d'une terrasse (générée par le serveur, plusieurs secondes).
  public func poster(terrasseID: Int) async throws -> Data {
    try await data(for: request("terrasses/\(terrasseID)/poster", [:]))
  }

  public func sendContact(name: String, email: String, message: String) async throws {
    var req = try request("contact", [:])
    req.httpMethod = "POST"
    req.setValue("application/json", forHTTPHeaderField: "Content-Type")
    req.httpBody = try JSONEncoder().encode(["name": name, "email": email, "message": message])
    _ = try await data(for: req)
  }

  // MARK: - Interne

  func request(_ path: String, _ params: [String: String]) throws -> URLRequest {
    guard var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
      throw APIError.invalidURL
    }
    if !params.isEmpty {
      components.queryItems = params.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
    }
    guard let url = components.url else { throw APIError.invalidURL }
    var req = URLRequest(url: url, timeoutInterval: 20)
    req.setValue(language, forHTTPHeaderField: "Accept-Language")
    return req
  }

  private func data(for request: URLRequest) async throws -> Data {
    let (data, response) = try await session.data(for: request)
    if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
      throw APIError.http(http.statusCode)
    }
    return data
  }

  private func get<T: Decodable>(_ path: String, _ params: [String: String]) async throws -> T {
    try JSONDecoder().decode(T.self, from: try await data(for: request(path, params)))
  }
}
