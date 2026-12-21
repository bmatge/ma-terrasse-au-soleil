import Foundation

/// Lecture d'une frise pour les widgets : ce qui se passe maintenant et ensuite.
public struct SunDay: Sendable {
  public let date: String
  public let slots: [TimelineSlot]
  public let bestWindow: BestWindow?

  public init(_ response: TimelineResponse) {
    date = response.date
    slots = response.slots
    bestWindow = response.meilleur_creneau
  }

  /// Créneau en cours à l'instant donné (les créneaux durent 15 minutes).
  public func slot(at instant: Date) -> TimelineSlot? {
    slots.last { slot in
      guard let start = ParisTime.instant(date: date, time: slot.time) else { return false }
      return start <= instant
    }.flatMap { slot in
      guard let start = ParisTime.instant(date: date, time: slot.time),
            instant.timeIntervalSince(start) < 15 * 60 else { return nil }
      return slot
    }
  }

  /// Heure du prochain changement entre « au soleil » et « pas au soleil » après l'instant donné.
  public func nextChange(after instant: Date) -> (time: String, becomesSunny: Bool)? {
    guard let current = slot(at: instant) else {
      // Avant la frise : le premier créneau ensoleillé à venir.
      let upcoming = slots.first { slot in
        slot.status.isSunny && (ParisTime.instant(date: date, time: slot.time).map { $0 > instant } ?? false)
      }
      return upcoming.map { ($0.time, true) }
    }
    guard let index = slots.firstIndex(of: current) else { return nil }
    let sunny = current.status.isSunny
    return slots[(index + 1)...].first { $0.status.isSunny != sunny }.map { ($0.time, !sunny) }
  }

  /// Instants où le statut affiché change : un widget n'a besoin que de ceux-là.
  public func changeInstants() -> [Date] {
    var result: [Date] = []
    var previous: SunStatus?
    for slot in slots where slot.status != previous {
      if let instant = ParisTime.instant(date: date, time: slot.time) { result.append(instant) }
      previous = slot.status
    }
    return result
  }
}
