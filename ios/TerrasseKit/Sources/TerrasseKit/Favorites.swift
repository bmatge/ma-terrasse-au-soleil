import Foundation

/// Favori : même forme que l'entrée `fav-terrasses` du `localStorage` du web.
public struct Favorite: Codable, Identifiable, Hashable, Sendable {
  public let id: Int
  public let nom: String
  public let adresse: String?

  public init(id: Int, nom: String, adresse: String?) {
    self.id = id
    self.nom = nom
    self.adresse = adresse
  }
}

/// Favoris rangés dans les préférences du groupe d'apps, pour que les widgets les lisent.
public struct FavoritesStore: @unchecked Sendable {
  public static let appGroup = "group.com.bmatge.ausoleil"
  static let key = "fav-terrasses"

  let defaults: UserDefaults

  /// Sans groupe d'apps disponible (tests, aperçus), on retombe sur les préférences standard.
  public init(defaults: UserDefaults? = nil) {
    self.defaults = defaults ?? UserDefaults(suiteName: FavoritesStore.appGroup) ?? .standard
  }

  public func all() -> [Favorite] {
    guard let data = defaults.data(forKey: Self.key) else { return [] }
    return (try? JSONDecoder().decode([Favorite].self, from: data)) ?? []
  }

  public func contains(_ id: Int) -> Bool { all().contains { $0.id == id } }

  /// Ajoute ou retire le favori ; renvoie la nouvelle liste.
  @discardableResult
  public func toggle(_ favorite: Favorite) -> [Favorite] {
    var list = all()
    if let index = list.firstIndex(where: { $0.id == favorite.id }) {
      list.remove(at: index)
    } else {
      list.append(favorite)
    }
    defaults.set(try? JSONEncoder().encode(list), forKey: Self.key)
    return list
  }
}
