import XCTest
@testable import TerrasseKit

final class RulesTests: XCTestCase {
  func nearbySummer() throws -> [NearbyTerrasse] {
    let url = SharedFixturesTests.root.appendingPathComponent("shared/fixtures/api/nearby_ete.json")
    return try JSONDecoder().decode(NearbyResponse.self, from: Data(contentsOf: url)).terrasses
  }

  func summerTimeline() throws -> TimelineResponse {
    let url = SharedFixturesTests.root.appendingPathComponent("shared/fixtures/api/timeline_ete.json")
    return try JSONDecoder().decode(TimelineResponse.self, from: Data(contentsOf: url))
  }

  func testSortPutsMatchingModeFirstThenDistance() throws {
    let terrasses = try nearbySummer()
    let sun = Rules.sorted(terrasses, mode: .sun)
    XCTAssertEqual(sun.last?.status, .ombre)
    XCTAssertEqual(sun.dropLast().map(\.distance_m), sun.dropLast().map(\.distance_m).sorted())
    XCTAssertEqual(Rules.sorted(terrasses, mode: .shade).first?.status, .ombre)
  }

  func testPlaceCategories() {
    XCTAssertEqual(PlaceCategory(placeType: "bar"), .cafe)
    XCTAssertEqual(PlaceCategory(placeType: "meal_takeaway"), .restaurant)
    XCTAssertEqual(PlaceCategory(placeType: "french_restaurant"), .autre)
    XCTAssertNil(PlaceCategory(placeType: nil))
  }

  func testUVLevels() {
    XCTAssertEqual(UVLevel(index: 2).level, "low")
    XCTAssertEqual(UVLevel(index: 2.1).level, "moderate")
    XCTAssertEqual(UVLevel(index: 7).level, "high")
    XCTAssertEqual(UVLevel(index: 11).level, "veryHigh")
  }

  func testHourlyKeepsTheSlotOfTheFullHour() throws {
    let hourly = Rules.hourly(try summerTimeline().slots)
    XCTAssertEqual(hourly["14:00"]?.time, "14:00")
    XCTAssertEqual(Set(SharedRules.hours).subtracting(hourly.keys), [])
  }

  func testParisTime() {
    // 21 juin 2026, 12:30 UTC = 14:30 à Paris.
    let date = Date(timeIntervalSince1970: 1_782_045_000)
    XCTAssertEqual(ParisTime.isoDate(date), "2026-06-21")
    XCTAssertEqual(ParisTime.currentHourKey(date), "14:00")
    XCTAssertEqual(ParisTime.currentHourKey(date.addingTimeInterval(6 * 3600)), "19:00")
    XCTAssertEqual(ParisTime.instant(date: "2026-06-21", time: "14:30"), date)
  }

  func testSunDayFollowsTheTimeline() throws {
    let day = SunDay(try summerTimeline())
    let noon = ParisTime.instant(date: "2026-06-21", time: "12:05")!
    XCTAssertEqual(day.slot(at: noon)?.time, "12:00")
    XCTAssertEqual(day.slot(at: noon)?.status, .soleil)
    // Le meilleur créneau de la fixture finit à 17:15 : c'est le prochain changement.
    let change = day.nextChange(after: noon)
    XCTAssertEqual(change?.time, "17:15")
    XCTAssertEqual(change?.becomesSunny, false)
    XCTAssertNil(day.slot(at: ParisTime.instant(date: "2026-06-21", time: "03:00")!))
    XCTAssertEqual(day.nextChange(after: ParisTime.instant(date: "2026-06-21", time: "03:00")!)?.time, "07:00")
    XCTAssertGreaterThan(day.changeInstants().count, 2)
  }

  func testFavoritesToggle() {
    let defaults = UserDefaults(suiteName: "TerrasseKitTests-\(UUID().uuidString)")!
    let store = FavoritesStore(defaults: defaults)
    XCTAssertTrue(store.all().isEmpty)
    store.toggle(Favorite(id: 583, nom: "CAFE LE BASTILLE", adresse: "8 PLACE DE LA BASTILLE"))
    XCTAssertTrue(store.contains(583))
    store.toggle(Favorite(id: 583, nom: "CAFE LE BASTILLE", adresse: nil))
    XCTAssertFalse(store.contains(583))
  }

  func testTranslationsAndVariables() throws {
    let fr = try XCTUnwrap(L10n.bundle(for: "fr")), ja = try XCTUnwrap(L10n.bundle(for: "ja"))
    XCTAssertEqual(L10n.t("detail.sunUntil", ["time": "17:45"], bundle: fr), "Soleil jusqu'à 17:45")
    XCTAssertEqual(L10n.t("ios.retry", bundle: fr), "Réessayer")
    XCTAssertNotEqual(L10n.t("status.soleil", bundle: ja), "status.soleil")
    for language in L10n.supportedLanguages { XCTAssertNotNil(L10n.bundle(for: language), language) }
  }

  func testRequestBuildsQueryAndLanguage() throws {
    let client = APIClient(language: "en")
    let request = try client.request("terrasses/nearby", ["lat": "48.85", "lon": "2.37", "radius": "200"])
    XCTAssertEqual(request.url?.absoluteString, "https://ausoleil.app/api/terrasses/nearby?lat=48.85&lon=2.37&radius=200")
    XCTAssertEqual(request.value(forHTTPHeaderField: "Accept-Language"), "en")
  }

  func testShare() {
    XCTAssertEqual(Rules.shareURL(terrasseID: 583).absoluteString, "https://ausoleil.app/terrasse/583")
    XCTAssertEqual(Rules.shareText(name: "Le Bastille", address: nil, mode: .sun), "☀️ Le Bastille — Paris")
  }
}
