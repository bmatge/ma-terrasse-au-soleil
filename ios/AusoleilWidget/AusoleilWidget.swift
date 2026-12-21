import AppIntents
import SwiftUI
import TerrasseKit
import WidgetKit

// MARK: - Choix de la terrasse

struct FavoriteEntity: AppEntity {
  static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "ios.widget.terrace.choose")
  static let defaultQuery = FavoriteQuery()

  let id: Int
  let name: String
  let address: String?

  init(_ favorite: Favorite) {
    id = favorite.id
    name = favorite.nom
    address = favorite.adresse
  }

  var displayRepresentation: DisplayRepresentation {
    DisplayRepresentation(title: "\(name)", subtitle: address.map { "\($0)" })
  }
}

struct FavoriteQuery: EntityQuery {
  func entities(for identifiers: [Int]) async throws -> [FavoriteEntity] {
    FavoritesStore().all().filter { identifiers.contains($0.id) }.map(FavoriteEntity.init)
  }

  func suggestedEntities() async throws -> [FavoriteEntity] {
    FavoritesStore().all().map(FavoriteEntity.init)
  }

  func defaultResult() async -> FavoriteEntity? {
    FavoritesStore().all().first.map(FavoriteEntity.init)
  }
}

struct SelectTerraceIntent: WidgetConfigurationIntent {
  static let title: LocalizedStringResource = "ios.widget.terrace.name"

  @Parameter(title: "ios.widget.terrace.choose")
  var terrace: FavoriteEntity?
}

// MARK: - Frise

struct TerraceEntry: TimelineEntry {
  enum State {
    case noFavorite
    case unavailable(name: String)
    case day(name: String, id: Int, day: SunDay)
  }

  let date: Date
  let state: State
}

struct TerraceProvider: AppIntentTimelineProvider {
  func placeholder(in context: Context) -> TerraceEntry {
    TerraceEntry(date: Date(), state: .unavailable(name: L10n.t("ios.widget.terrace.name")))
  }

  func snapshot(for configuration: SelectTerraceIntent, in context: Context) async -> TerraceEntry {
    await entries(for: configuration).first ?? placeholder(in: context)
  }

  func timeline(for configuration: SelectTerraceIntent, in context: Context) async -> Timeline<TerraceEntry> {
    let entries = await entries(for: configuration)
    // La couverture nuageuse évolue : on redemande la frise toutes les heures,
    // et au plus tard au passage à minuit.
    let now = Date()
    let midnight = ParisTime.calendar.startOfDay(for: now.nextDay)
    return Timeline(entries: entries, policy: .after(min(now.addingTimeInterval(3600), midnight)))
  }

  /// Une entrée maintenant, puis une à chaque changement de statut : le serveur donne
  /// toute la journée en un appel, le widget n'a rien à calculer.
  private func entries(for configuration: SelectTerraceIntent) async -> [TerraceEntry] {
    let now = Date()
    let favorites = FavoritesStore().all()
    guard let favorite = favorites.first(where: { $0.id == configuration.terrace?.id }) ?? favorites.first else {
      return [TerraceEntry(date: now, state: .noFavorite)]
    }
    guard let response = try? await APIClient().timeline(terrasseID: favorite.id) else {
      return [TerraceEntry(date: now, state: .unavailable(name: favorite.nom))]
    }
    let day = SunDay(response)
    let name = response.terrasse.displayName
    let instants = [now] + day.changeInstants().filter { $0 > now }
    return instants.map { TerraceEntry(date: $0, state: .day(name: name, id: favorite.id, day: day)) }
  }
}

private extension Date {
  var nextDay: Date { ParisTime.calendar.date(byAdding: .day, value: 1, to: self) ?? addingTimeInterval(86_400) }
}

// MARK: - Vues

struct TerraceWidgetView: View {
  let entry: TerraceEntry
  @Environment(\.widgetFamily) private var family

  var body: some View {
    switch entry.state {
    case .noFavorite:
      message(L10n.t("ios.widget.noFavorite"), icon: "heart")
    case .unavailable(let name):
      message(name, detail: L10n.t("ios.widget.unavailable"), icon: "wifi.slash")
    case .day(let name, let id, let day):
      content(name: name, day: day)
        .widgetURL(URL(string: "ausoleil://terrasse/\(id)"))
    }
  }

  @ViewBuilder
  private func content(name: String, day: SunDay) -> some View {
    let slot = day.slot(at: entry.date)
    let status = slot?.status ?? .nuit
    let sunny = status.isSunny
    let next = nextLine(day)
    switch family {
    case .accessoryInline:
      Label("\(name) · \(statusLabel(status))", systemImage: icon(status))
    case .accessoryRectangular:
      VStack(alignment: .leading, spacing: 1) {
        Label(statusLabel(status), systemImage: icon(status)).font(.headline).widgetAccentable()
        Text(name).font(.caption).lineLimit(1)
        if let next { Text(next).font(.caption2).lineLimit(1) }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    default:
      VStack(alignment: .leading, spacing: 6) {
        HStack {
          Image(systemName: icon(status)).font(.title2)
            .foregroundStyle(sunny ? Theme.sun.accent : Theme.shade.textSoft)
          Spacer()
          if let uv = slot?.uv_index, uv > 0, family != .systemSmall {
            Text("UV \(uv.formatted())").font(.caption2.weight(.semibold))
              .foregroundStyle(Theme.uv[UVLevel(index: uv).level] ?? Theme.sun.accentDark)
          }
        }
        Text(statusLabel(status)).font(.headline)
          .foregroundStyle(sunny ? Theme.sun.accentDark : Theme.shade.text)
        Text(name).font(.caption).foregroundStyle(Theme.sun.textSoft).lineLimit(family == .systemSmall ? 2 : 1)
        Spacer(minLength: 0)
        if family == .systemMedium { DayBar(day: day, now: entry.date) }
        if let next { Text(next).font(.caption2).foregroundStyle(Theme.sun.textMuted).lineLimit(1) }
      }
    }
  }

  private func message(_ title: String, detail: String? = nil, icon: String) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Image(systemName: icon)
      Text(title).font(.caption.weight(.semibold))
      if let detail { Text(detail).font(.caption2) }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
  }

  private func statusLabel(_ status: SunStatus) -> String {
    L10n.t(Theme.status[status.rawValue]?.labelKey ?? "status.ombre")
  }

  private func icon(_ status: SunStatus) -> String {
    switch status {
    case .soleil: "sun.max.fill"
    case .mitige: "cloud.sun.fill"
    case .couvert: "cloud.fill"
    case .nuit: "moon.fill"
    case .ombre, .ombre_batiment: "building.2.fill"
    }
  }

  private func nextLine(_ day: SunDay) -> String? {
    guard let change = day.nextChange(after: entry.date) else {
      return day.slots.contains { $0.status.isSunny } ? nil : L10n.t("ios.widget.noSunToday")
    }
    return L10n.t(change.becomesSunny ? "ios.widget.sunFrom" : "detail.sunUntil", ["time": change.time])
  }
}

/// La journée en une bande : un segment par créneau de 15 minutes, repère sur l'heure courante.
struct DayBar: View {
  let day: SunDay
  let now: Date

  var body: some View {
    let slots = day.slots.filter { $0.status != .nuit }
    let current = day.slot(at: now)
    HStack(spacing: 0) {
      ForEach(Array(slots.enumerated()), id: \.offset) { _, slot in
        Rectangle()
          .fill(slot.status.isSunny ? Theme.sun.badge : Theme.shade.border)
          .overlay(alignment: .bottom) {
            if slot == current { Rectangle().fill(Theme.sun.accentDark).frame(height: 3) }
          }
      }
    }
    .frame(height: 12)
    .clipShape(Capsule())
    .accessibilityHidden(true)
  }
}

// MARK: - Déclaration

struct TerraceWidget: Widget {
  var body: some WidgetConfiguration {
    AppIntentConfiguration(kind: "TerraceWidget", intent: SelectTerraceIntent.self, provider: TerraceProvider()) { entry in
      TerraceWidgetView(entry: entry)
        .containerBackground(Theme.sun.bg, for: .widget)
    }
    .configurationDisplayName(L10n.t("ios.widget.terrace.name"))
    .description(L10n.t("ios.widget.terrace.description"))
    .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
  }
}

@main
struct AusoleilWidgetBundle: WidgetBundle {
  var body: some Widget { TerraceWidget() }
}
