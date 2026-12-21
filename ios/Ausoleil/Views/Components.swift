import SwiftUI
import TerrasseKit

func t(_ key: String, _ variables: [String: String] = [:]) -> String { L10n.t(key, variables) }

extension Date {
  /// Demain à la même heure, calendrier de Paris.
  var nextDay: Date { ParisTime.calendar.date(byAdding: .day, value: 1, to: self) ?? addingTimeInterval(86_400) }
}

struct StatusBadge: View {
  let status: SunStatus

  var body: some View {
    let config = Theme.status[status.rawValue] ?? Theme.status[SharedRules.fallbackStatus]!
    Text(t(config.labelKey))
      .font(.caption.weight(.semibold))
      .padding(.horizontal, 10).padding(.vertical, 3)
      .foregroundStyle(config.color)
      .background(config.icon == "sun" ? Theme.statusBadgeSun : Theme.statusBadgeShade, in: Capsule())
  }
}

struct ModeToggle: View {
  @Environment(AppModel.self) private var model

  var body: some View {
    HStack(spacing: 2) {
      pill(.sun, icon: "sun.max.fill", label: t("mode.sun"), palette: Theme.sun)
      pill(.shade, icon: "umbrella.fill", label: t("mode.shade"), palette: Theme.shade)
    }
    .padding(3)
    .background(model.theme.border, in: Capsule())
  }

  private func pill(_ mode: SunMode, icon: String, label: String, palette: ThemePalette) -> some View {
    let active = model.mode == mode
    return Button {
      withAnimation(.easeInOut(duration: 0.2)) { model.mode = mode }
    } label: {
      Label(label, systemImage: icon)
        .font(.footnote.weight(active ? .semibold : .regular))
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, 10).padding(.vertical, 6)
        .foregroundStyle(active ? .white : palette.textMuted)
        .background(active ? palette.accent : .clear, in: Capsule())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(active ? .isSelected : [])
  }
}

/// Pastille de choix (heure, rayon, type de lieu).
struct Chip: View {
  let label: String
  let active: Bool
  let action: () -> Void
  @Environment(AppModel.self) private var model

  var body: some View {
    Button(action: action) {
      Text(label)
        .font(.footnote.weight(active ? .semibold : .regular))
        .padding(.horizontal, 13).padding(.vertical, 7)
        .foregroundStyle(active ? .white : model.theme.textSoft)
        .background(active ? model.theme.accent : model.theme.bgCard, in: Capsule())
        .overlay(Capsule().stroke(active ? model.theme.accent : model.theme.border, lineWidth: 1.5))
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(active ? .isSelected : [])
  }
}

struct Card<Content: View>: View {
  var highlighted = false
  @ViewBuilder var content: Content
  @Environment(AppModel.self) private var model

  var body: some View {
    content
      .padding(16)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(model.theme.bgCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
      .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
        .stroke(highlighted ? model.theme.accent.opacity(0.35) : model.theme.border.opacity(0.7), lineWidth: 1))
      .compositingGroup()   // une seule ombre pour la carte, pas une par élément
      .shadow(color: model.theme.shadow.opacity(0.6), radius: 10, y: 4)
  }
}

struct FavoriteButton: View {
  let id: Int
  let nom: String
  let adresse: String?
  @Environment(AppModel.self) private var model

  var body: some View {
    let isFavorite = model.isFavorite(id)
    Button {
      model.toggleFavorite(id: id, nom: nom, adresse: adresse)
    } label: {
      Image(systemName: isFavorite ? "heart.fill" : "heart")
        .symbolEffect(.bounce, value: isFavorite)
        .foregroundStyle(isFavorite ? Theme.favorite : model.theme.textMuted)
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(t(isFavorite ? "detail.removeFavorite" : "detail.addFavorite"))
  }
}

/// Type de lieu, prix, note : la ligne d'informations d'un établissement.
struct PlaceFacts: View {
  let placeType: String?
  let priceLevel: Int?
  @Environment(AppModel.self) private var model

  var body: some View {
    HStack(spacing: 8) {
      if let category = PlaceCategory(placeType: placeType) {
        Label(t(category.labelKey), systemImage: category == .cafe ? "cup.and.saucer.fill" : category == .restaurant ? "fork.knife" : "mappin")
      }
      if let priceLevel, priceLevel > 0 { Text(String(repeating: "€", count: priceLevel)) }
    }
    .font(.caption)
    .foregroundStyle(model.theme.textSoft)
  }
}

struct TerrasseCard: View {
  let terrasse: NearbyTerrasse
  @Environment(AppModel.self) private var model

  var body: some View {
    Card(highlighted: model.mode.matches(terrasse.status)) {
      HStack(alignment: .top, spacing: 12) {
        StatusIcon(status: terrasse.status)
        VStack(alignment: .leading, spacing: 4) {
          HStack(spacing: 8) {
            Text(terrasse.displayName).font(.headline).foregroundStyle(model.theme.text)
            StatusBadge(status: terrasse.status)
          }
          if let commercial = terrasse.nom_commercial, commercial != terrasse.nom {
            Text(terrasse.nom).font(.caption).foregroundStyle(model.theme.textMuted)
          }
          if let adresse = terrasse.adresse {
            Text(adresse).font(.footnote).foregroundStyle(model.theme.textMuted)
          }
          PlaceFacts(placeType: terrasse.place_type, priceLevel: nil)
          HStack(spacing: 12) {
            Text("\(terrasse.distance_m) m")
            if terrasse.terrasse_count > 1 { Text(t("ios.terraceCount", ["count": String(terrasse.terrasse_count)])) }
            if let surface = terrasse.surface_m2, surface > 0 { Text("\(surface.formatted()) m²") }
            if let until = terrasse.soleil_jusqua {
              Text(t("detail.sunUntil", ["time": until])).foregroundStyle(Theme.sun.accentDark)
            }
            if !terrasse.has_profile { Text(t("detail.estimated")).italic().foregroundStyle(model.theme.textMuted) }
          }
          .font(.caption)
          .foregroundStyle(model.theme.textSoft)
        }
        Spacer(minLength: 0)
        FavoriteButton(id: terrasse.id, nom: terrasse.nom, adresse: terrasse.adresse)
      }
    }
  }
}

struct ErrorBanner: View {
  let message: String
  var retry: (() -> Void)?

  var body: some View {
    HStack {
      Image(systemName: "exclamationmark.triangle.fill")
      Text(message).font(.footnote)
      Spacer(minLength: 0)
      if let retry { Button(t("ios.retry"), action: retry).font(.footnote.weight(.semibold)) }
    }
    .foregroundStyle(Theme.alertText)
    .padding(12)
    .background(Theme.alertBg, in: RoundedRectangle(cornerRadius: 10))
    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.alertBorder))
  }
}

extension View {
  /// Destinations communes à toutes les piles de navigation.
  func routeDestinations() -> some View {
    navigationDestination(for: Route.self) { route in
      switch route {
      case .results(let query): ResultsView(query: query)
      case .detail(let id, let date, let hour): DetailView(terrasseID: id, date: date, hour: hour)
      }
    }
  }
}
