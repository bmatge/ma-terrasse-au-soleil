import XCTest
@testable import TerrasseKit

/// Les fixtures de `shared/fixtures/api` sont validées contre les schémas Pydantic par
/// `backend/tests/test_contract_fixtures.py` ; ici on vérifie que Swift les décode toutes.
final class SharedFixturesTests: XCTestCase {
  // ios/TerrasseKit/Tests/TerrasseKitTests/ → racine du dépôt
  static let root = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

  func fixture<T: Decodable>(_ name: String, as type: T.Type = T.self) throws -> T {
    let url = Self.root.appendingPathComponent("shared/fixtures/api/\(name)")
    return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
  }

  func testSearchAndGeocodeDecode() throws {
    let search: [Terrasse] = try fixture("search.json")
    XCTAssertFalse(search.isEmpty)
    XCTAssertEqual(search[0].displayName, "Le Bastille")
    let geocode: [GeocodeResult] = try fixture("geocode.json")
    XCTAssertEqual(geocode.first?.postcode, "75011")
  }

  func testNearbyDecodes() throws {
    for name in ["nearby_hiver_couvert.json", "nearby_ete.json"] {
      let nearby: NearbyResponse = try fixture(name)
      XCTAssertEqual(nearby.terrasses.count, 5, name)
    }
    let summer: NearbyResponse = try fixture("nearby_ete.json")
    XCTAssertEqual(summer.terrasses[0].soleil_jusqua, "17:45")
    XCTAssertFalse(summer.terrasses[4].has_profile)
    XCTAssertEqual(summer.terrasses.map(\.status), [.soleil, .soleil, .mitige, .ombre, .soleil])
  }

  func testTimelinesDecode() throws {
    let winter: TimelineResponse = try fixture("timeline_hiver_couvert.json")
    XCTAssertNil(winter.meilleur_creneau)
    XCTAssertEqual(winter.siblings?.count, 3)
    let summer: TimelineResponse = try fixture("timeline_ete.json")
    XCTAssertEqual(summer.meilleur_creneau, BestWindow(debut: "07:00", fin: "17:15", duree_minutes: 615))
    XCTAssertTrue(summer.slots.contains { $0.status == .ombre_batiment })
  }

  func testFixtureStatusesAreAllKnown() throws {
    // Le décodage replie une valeur inconnue sur « ombre » : on vérifie ici qu'aucune
    // fixture n'en contient, sinon ce repli masquerait une dérive du contrat.
    let known = Set(SunStatus.allCases.map(\.rawValue))
    for name in ["nearby_hiver_couvert.json", "nearby_ete.json", "timeline_hiver_couvert.json", "timeline_ete.json"] {
      let url = Self.root.appendingPathComponent("shared/fixtures/api/\(name)")
      let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
      let rows = (json["terrasses"] ?? json["slots"]) as! [[String: Any]]
      XCTAssertTrue(Set(rows.map { $0["status"] as! String }).isSubset(of: known), name)
    }
  }

  func testNearbyDecodesWithoutHasProfile() throws {
    // Réponse d'un serveur antérieur à l'ajout de `has_profile`.
    let json = #"{"id":1,"nom":"A","adresse":null,"lat":48.85,"lon":2.37,"distance_m":66,"status":"nuit","soleil_jusqua":null}"#
    let terrasse = try JSONDecoder().decode(NearbyTerrasse.self, from: Data(json.utf8))
    XCTAssertTrue(terrasse.has_profile)
    XCTAssertEqual(terrasse.terrasse_count, 1)
  }

  func testMeteoForecastFlag() throws {
    // Absent : serveur plus ancien, prévisions réputées disponibles. Faux : date au-delà des prévisions.
    let old = #"{"cloud_cover":20,"status":"degage","precipitation_probability":0,"uv_index":1.2}"#
    XCTAssertTrue(try JSONDecoder().decode(MeteoInfo.self, from: Data(old.utf8)).forecast_available)
    let beyond = #"{"cloud_cover":0,"status":"degage","precipitation_probability":0,"uv_index":0,"forecast_available":false}"#
    XCTAssertFalse(try JSONDecoder().decode(MeteoInfo.self, from: Data(beyond.utf8)).forecast_available)
  }

  func testUnknownStatusFallsBackToShade() throws {
    let status = try JSONDecoder().decode([SunStatus].self, from: Data(#"["brume"]"#.utf8))
    XCTAssertEqual(status, [.ombre])
  }
}
