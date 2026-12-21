import SwiftUI
import TerrasseKit

/// Un favori avec son ensoleillement du moment (un appel `/timeline` par favori affiché).
struct FavoriteRow: View {
  let favorite: Favorite
  @Environment(AppModel.self) private var model
  @State private var day: SunDay?

  var body: some View {
    let now = Date()
    let slot = day?.slot(at: now)
    NavigationLink(value: Route.detail(id: favorite.id, date: ParisTime.isoDate(), hour: ParisTime.currentHourKey())) {
      Card(highlighted: slot.map { model.mode.matches($0.status) } ?? false) {
        HStack(spacing: 12) {
          StatusIcon(status: day == nil ? nil : slot?.status ?? .nuit)
          VStack(alignment: .leading, spacing: 3) {
            Text(favorite.nom).font(.subheadline.weight(.semibold)).foregroundStyle(model.theme.text)
            if let adresse = favorite.adresse {
              Text(adresse).font(.caption).foregroundStyle(model.theme.textMuted).lineLimit(1)
            }
            if let day { Text(summary(day, at: now)).font(.caption.weight(.medium)).foregroundStyle(model.theme.accentDark) }
          }
          Spacer(minLength: 0)
          if let slot { StatusBadge(status: slot.status) }
          Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(model.theme.textMuted)
        }
      }
    }
    .buttonStyle(.plain)
    .task(id: favorite.id) {
      guard let response = try? await model.api.timeline(terrasseID: favorite.id, date: ParisTime.isoDate()) else { return }
      withAnimation { day = SunDay(response) }
    }
  }

  /// « Soleil jusqu'à 16:30 », « Soleil à 14:00 » ou « Pas de soleil aujourd'hui ».
  private func summary(_ day: SunDay, at now: Date) -> String {
    let sunny = day.slot(at: now)?.status.isSunny ?? false
    guard let change = day.nextChange(after: now) else {
      return sunny ? t("status.soleil") : t("ios.widget.noSunToday")
    }
    return change.becomesSunny ? t("ios.widget.sunFrom", ["time": change.time]) : t("detail.sunUntil", ["time": change.time])
  }
}

/// Appel à l'action quand il n'y a pas encore de favori.
struct FavoritesCallToAction: View {
  @Environment(AppModel.self) private var model

  var body: some View {
    VStack(spacing: 14) {
      ZStack {
        Circle().fill(Theme.favorite.opacity(0.12)).frame(width: 72, height: 72)
        Image(systemName: "heart.fill").font(.system(size: 30)).foregroundStyle(Theme.favorite)
          .symbolEffect(.pulse)
      }
      .accessibilityHidden(true)
      Text(t("ios.favCta.title")).font(.headline).foregroundStyle(model.theme.text).multilineTextAlignment(.center)
      Text(t("ios.favCta.text")).font(.subheadline).foregroundStyle(model.theme.textSoft).multilineTextAlignment(.center)
      Button { model.tab = .search } label: {
        Label(t("ios.favCta.button"), systemImage: "magnifyingglass")
      }
      .buttonStyle(PrimaryButtonStyle())
    }
    .padding(22)
    .frame(maxWidth: .infinity)
    .background(model.theme.bgCard, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
      .strokeBorder(model.theme.accent.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])))
  }
}
