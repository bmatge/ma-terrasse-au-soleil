import Foundation

/// Mode d'affichage : on cherche du soleil, ou de l'ombre.
public enum SunMode: String, Codable, Sendable, CaseIterable {
  case sun, shade

  /// Un statut « convient » s'il correspond à ce qu'on cherche.
  public func matches(_ status: SunStatus) -> Bool {
    self == .sun ? status.isSunny : !status.isSunny
  }
}

public enum PlaceCategory: String, Sendable, CaseIterable {
  case restaurant, cafe, autre

  /// Ramène un type Google Places aux trois catégories affichées (comme le web).
  public init?(placeType: String?) {
    guard let placeType, !placeType.isEmpty else { return nil }
    self.init(rawValue: SharedRules.placeTypeMap[placeType] ?? SharedRules.placeTypeFallback)
  }

  public var labelKey: String { SharedRules.placeTypeLabelKeys[rawValue] ?? "placeType.autre" }
}

public struct UVLevel: Equatable, Sendable {
  public let level: String
  public let labelKey: String

  public init(index: Double) {
    let match = SharedRules.uvLevels.first { $0.max.map { index <= $0 } ?? true } ?? SharedRules.uvLevels.last!
    level = match.level
    labelKey = match.labelKey
  }
}

public enum Rules {
  /// Tri de la liste des résultats : d'abord ce qui convient au mode, puis par distance.
  public static func sorted(_ terrasses: [NearbyTerrasse], mode: SunMode) -> [NearbyTerrasse] {
    terrasses.sorted { a, b in
      let am = mode.matches(a.status), bm = mode.matches(b.status)
      if am != bm { return am }
      return a.distance_m < b.distance_m
    }
  }

  /// Catégories présentes dans les résultats, de la plus fréquente à la moins fréquente.
  public static func availableCategories(_ terrasses: [NearbyTerrasse]) -> [(category: PlaceCategory, count: Int)] {
    var counts: [PlaceCategory: Int] = [:]
    for terrasse in terrasses {
      if let category = PlaceCategory(placeType: terrasse.place_type) { counts[category, default: 0] += 1 }
    }
    return counts.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key.rawValue < $1.key.rawValue }
      .map { ($0.key, $0.value) }
  }

  /// Un créneau par heure pleine, comme le curseur horaire du web : le créneau `HH:00`
  /// s'il existe, sinon le premier de l'heure.
  public static func hourly(_ slots: [TimelineSlot]) -> [String: TimelineSlot] {
    var map: [String: TimelineSlot] = [:]
    for slot in slots {
      let key = String(slot.time.prefix(2)) + ":00"
      if map[key] == nil || slot.time.hasSuffix(":00") { map[key] = slot }
    }
    return map
  }

  /// Texte de partage d'une terrasse, identique à celui du web.
  public static func shareText(name: String, address: String?, mode: SunMode) -> String {
    "\(mode == .sun ? "☀️" : "🌤️") \(name) — \(address ?? "Paris")"
  }

  public static func shareURL(terrasseID: Int?) -> URL {
    terrasseID.map { APIClient.siteURL.appendingPathComponent("terrasse/\($0)") } ?? APIClient.siteURL
  }
}

/// Dates et heures de Paris, aux formats attendus par l'API.
public enum ParisTime {
  public static let timeZone = TimeZone(identifier: "Europe/Paris")!

  public static var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    return calendar
  }

  /// `yyyy-MM-dd`
  public static func isoDate(_ date: Date = Date()) -> String {
    let c = calendar.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
  }

  /// Heure pleine courante bornée à la plage proposée (9 h – 19 h), ex. `14:00`.
  public static func currentHourKey(_ date: Date = Date()) -> String {
    let hours = SharedRules.hours.compactMap { Int($0.prefix(2)) }
    let hour = min(max(calendar.component(.hour, from: date), hours.min() ?? 9), hours.max() ?? 19)
    return String(format: "%02d:00", hour)
  }

  /// `yyyy-MM-dd'T'HH:mm:ss` à partir d'une date ISO et d'une clé d'heure.
  public static func datetime(date: String, hourKey: String) -> String { "\(date)T\(hourKey):00" }

  /// Instant correspondant à un créneau `HH:mm` d'une date ISO, à l'heure de Paris.
  public static func instant(date: String, time: String) -> Date? {
    let d = date.split(separator: "-").compactMap { Int($0) }
    let t = time.split(separator: ":").compactMap { Int($0) }
    guard d.count == 3, t.count >= 2 else { return nil }
    return calendar.date(from: DateComponents(year: d[0], month: d[1], day: d[2], hour: t[0], minute: t[1]))
  }
}

public extension Rules {
  /// Point situé à `distance` mètres dans la direction `bearing` (degrés, 0 = nord).
  static func destination(latitude: Double, longitude: Double, bearing: Double, distance: Double) -> (latitude: Double, longitude: Double) {
    let radius = 6_371_000.0
    let d = distance / radius, b = bearing * .pi / 180
    let lat1 = latitude * .pi / 180, lon1 = longitude * .pi / 180
    let lat2 = asin(sin(lat1) * cos(d) + cos(lat1) * sin(d) * cos(b))
    let lon2 = lon1 + atan2(sin(b) * sin(d) * cos(lat1), cos(d) - sin(lat1) * sin(lat2))
    return (lat2 * 180 / .pi, lon2 * 180 / .pi)
  }
}
