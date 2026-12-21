import Foundation

// Modèles du contrat d'API. Les noms de champs sont ceux du JSON (schémas Pydantic
// de backend/app/schemas) ; les fixtures de shared/fixtures/api en sont la référence.

/// Statut d'ensoleillement. `/nearby` renvoie `ombre`, `/timeline` renvoie `ombre_batiment`.
public enum SunStatus: String, Codable, Sendable, CaseIterable {
  case soleil, mitige, couvert, ombre, ombre_batiment, nuit

  /// Une valeur inconnue (ajoutée plus tard côté serveur) est traitée comme de l'ombre.
  public init(from decoder: Decoder) throws {
    let raw = try decoder.singleValueContainer().decode(String.self)
    self = SunStatus(rawValue: raw) ?? SunStatus(rawValue: SharedRules.fallbackStatus) ?? .ombre
  }

  public var isSunny: Bool { SharedRules.sunnyStatuses.contains(rawValue) }
}

public struct Terrasse: Codable, Identifiable, Hashable, Sendable {
  public let id: Int
  public let nom: String
  public let nom_commercial: String?
  public let adresse: String?
  public let arrondissement: String?
  public let lat: Double
  public let lon: Double
  public let price_level: Int?
  public let place_type: String?
  public let rating: Double?
  public let user_rating_count: Int?
  public let phone: String?
  public let website: String?
  public let google_maps_uri: String?
  public let surface_m2: Double?
  public let terrasse_count: Int

  public var displayName: String { nom_commercial ?? nom }
}

public struct TimelineSlot: Codable, Hashable, Sendable {
  public let time: String
  public let sun_altitude: Double
  public let sun_azimuth: Double
  public let urban_sunny: Bool
  public let cloud_cover: Int
  public let uv_index: Double
  public let status: SunStatus
}

public struct BestWindow: Codable, Hashable, Sendable {
  public let debut: String
  public let fin: String
  public let duree_minutes: Int
}

public struct SiblingTerrasse: Codable, Identifiable, Hashable, Sendable {
  public let id: Int
  public let adresse: String?
  public let typologie: String?
  public let surface_m2: Double?
  public let lat: Double
  public let lon: Double
}

public struct TimelineResponse: Codable, Hashable, Sendable {
  public let terrasse: Terrasse
  public let date: String
  public let slots: [TimelineSlot]
  public let meilleur_creneau: BestWindow?
  public let meteo_resume: String
  public let siblings: [SiblingTerrasse]?
  public let surface_totale_m2: Double?
}

public struct MeteoInfo: Codable, Hashable, Sendable {
  public let cloud_cover: Int
  /// `degage`, `mitige` ou `couvert`.
  public let status: String
  public let precipitation_probability: Int
  public let uv_index: Double
  /// Faux au-delà des prévisions météo : les statuts sont alors estimés sans nuages.
  public let forecast_available: Bool

  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    cloud_cover = try container.decode(Int.self, forKey: .cloud_cover)
    status = try container.decode(String.self, forKey: .status)
    precipitation_probability = try container.decode(Int.self, forKey: .precipitation_probability)
    uv_index = try container.decode(Double.self, forKey: .uv_index)
    // Absent des réponses d'un serveur plus ancien : les prévisions sont alors réputées disponibles.
    forecast_available = try container.decodeIfPresent(Bool.self, forKey: .forecast_available) ?? true
  }
}

public struct NearbyTerrasse: Codable, Identifiable, Hashable, Sendable {
  public let id: Int
  public let nom: String
  public let nom_commercial: String?
  public let adresse: String?
  public let lat: Double
  public let lon: Double
  public let distance_m: Int
  public let status: SunStatus
  public let soleil_jusqua: String?
  public let has_profile: Bool
  public let price_level: Int?
  public let place_type: String?
  public let rating: Double?
  public let user_rating_count: Int?
  public let surface_m2: Double?
  public let terrasse_count: Int

  public var displayName: String { nom_commercial ?? nom }

  /// `has_profile` et `terrasse_count` ont une valeur par défaut côté serveur, et
  /// `has_profile` manque dans les réponses des versions déployées avant décembre 2026.
  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    id = try c.decode(Int.self, forKey: .id)
    nom = try c.decode(String.self, forKey: .nom)
    nom_commercial = try c.decodeIfPresent(String.self, forKey: .nom_commercial)
    adresse = try c.decodeIfPresent(String.self, forKey: .adresse)
    lat = try c.decode(Double.self, forKey: .lat)
    lon = try c.decode(Double.self, forKey: .lon)
    distance_m = try c.decode(Int.self, forKey: .distance_m)
    status = try c.decode(SunStatus.self, forKey: .status)
    soleil_jusqua = try c.decodeIfPresent(String.self, forKey: .soleil_jusqua)
    has_profile = try c.decodeIfPresent(Bool.self, forKey: .has_profile) ?? true
    price_level = try c.decodeIfPresent(Int.self, forKey: .price_level)
    place_type = try c.decodeIfPresent(String.self, forKey: .place_type)
    rating = try c.decodeIfPresent(Double.self, forKey: .rating)
    user_rating_count = try c.decodeIfPresent(Int.self, forKey: .user_rating_count)
    surface_m2 = try c.decodeIfPresent(Double.self, forKey: .surface_m2)
    terrasse_count = try c.decodeIfPresent(Int.self, forKey: .terrasse_count) ?? 1
  }
}

public struct NearbyResponse: Codable, Hashable, Sendable {
  public let meteo: MeteoInfo
  public let terrasses: [NearbyTerrasse]
}

public struct GeocodeResult: Codable, Hashable, Sendable {
  public let lat: Double
  public let lon: Double
  public let label: String
  public let postcode: String
}
