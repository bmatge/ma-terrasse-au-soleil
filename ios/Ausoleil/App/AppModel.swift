import Foundation
import Observation
import SwiftUI
import TerrasseKit
import WidgetKit

/// Destinations de navigation, communes aux onglets.
enum Route: Hashable {
  case results(ResultsQuery)
  case detail(id: Int, date: String, hour: String)
}

struct ResultsQuery: Hashable {
  var title: String
  var lat: Double
  var lon: Double
  var date: String
  var hour: String
  var radius: Int
}

enum AppTab: Hashable { case home, search, favorites, about }

@Observable
final class AppModel {
  var mode: SunMode = .sun
  var tab: AppTab = .home
  var homePath: [Route] = []
  private(set) var favorites: [Favorite]
  /// Présentation de première ouverture ; `-onboardingDone YES` au lancement la saute.
  var showOnboarding = !UserDefaults.standard.bool(forKey: "onboardingDone")

  let api = APIClient()
  let location = LocationProvider()
  private let store = FavoritesStore()

  init() {
    favorites = store.all()
    #if DEBUG
    // `-demoFavorites "583|Le Bastille|8 place de la Bastille;…"` : favoris fictifs, non enregistrés (captures d'écran).
    if let demo = UserDefaults.standard.string(forKey: "demoFavorites") {
      favorites = demo.split(separator: ";").compactMap { item in
        let fields = item.split(separator: "|").map(String.init)
        guard fields.count >= 2, let id = Int(fields[0]) else { return nil }
        return Favorite(id: id, nom: fields[1], adresse: fields.count > 2 ? fields[2] : nil)
      }
    }
    #endif
    applyInitialRoute()
  }

  /// Écran d'arrivée imposé au lancement (`-initialRoute terrasse/583`, `results`, `search`,
  /// `favorites`, `about`) : sert aux captures d'écran et aux vérifications sur simulateur.
  private func applyInitialRoute() {
    guard let route = UserDefaults.standard.string(forKey: "initialRoute") else { return }
    let today = AppClock.today, hour = UserDefaults.standard.string(forKey: "initialHour") ?? AppClock.hourKey
    if UserDefaults.standard.string(forKey: "initialMode") == "shade" { mode = .shade }
    switch route {
    case "search": tab = .search
    case "favorites": tab = .favorites
    case "about": tab = .about
    case "results":
      // `-initialPlace "Odéon|48.8522|2.3387"` change le lieu ; Bastille par défaut.
      let place = (UserDefaults.standard.string(forKey: "initialPlace") ?? "Bastille|48.8533|2.3692").split(separator: "|")
      guard place.count == 3, let lat = Double(place[1]), let lon = Double(place[2]) else { return }
      homePath = [.results(ResultsQuery(title: String(place[0]), lat: lat, lon: lon, date: today, hour: hour, radius: 200))]
    default:
      if route.hasPrefix("terrasse/"), let id = Int(route.dropFirst(9)) {
        homePath = [.detail(id: id, date: UserDefaults.standard.string(forKey: "initialDate") ?? today, hour: hour)]
      }
    }
  }

  func finishOnboarding() {
    UserDefaults.standard.set(true, forKey: "onboardingDone")
    showOnboarding = false
  }

  var theme: ThemePalette { mode == .sun ? Theme.sun : Theme.shade }

  func isFavorite(_ id: Int) -> Bool { favorites.contains { $0.id == id } }

  func toggleFavorite(id: Int, nom: String, adresse: String?) {
    favorites = store.toggle(Favorite(id: id, nom: nom, adresse: adresse))
    WidgetCenter.shared.reloadAllTimelines()
  }

  /// Lien d'un widget ou lien externe : `ausoleil://terrasse/583`.
  func open(_ url: URL) {
    guard url.host == "terrasse", let id = Int(url.lastPathComponent) else { return }
    tab = .home
    homePath = [.detail(id: id, date: AppClock.today, hour: AppClock.hourKey)]
  }
}
