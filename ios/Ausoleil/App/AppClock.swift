import Foundation
import TerrasseKit

/// L'instant courant de l'app. En Debug, `-demoNow 2027-06-21T13:00` le fige (heure de Paris)
/// pour les captures d'écran de la fiche App Store ; en Release, c'est toujours l'heure réelle.
enum AppClock {
  static var now: Date {
    #if DEBUG
    if let fixed { return fixed }
    #endif
    return Date()
  }

  static var today: String { ParisTime.isoDate(now) }
  static var hourKey: String { ParisTime.currentHourKey(now) }

  #if DEBUG
  private static let fixed: Date? = UserDefaults.standard.string(forKey: "demoNow").flatMap { value in
    let parts = value.split(separator: "T")
    return parts.count == 2 ? ParisTime.instant(date: String(parts[0]), time: String(parts[1])) : nil
  }
  #endif
}
